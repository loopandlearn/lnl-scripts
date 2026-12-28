#!/bin/bash # script BuildWithSecrets.sh

#!inline common.sh
#!inline build_warning.sh
#!inline run_script.sh
#!inline fastlane_functions.sh
#!inline read_secrets_functions.sh

# Set default values only if they haven't been defined as environment variables
: ${SCRIPT_BRANCH:="main"}

############################################################
# The apps that can be built with the six secrets
############################################################

SECRETS_APPS=("Loop" "Trio" "LoopFollow" "LoopFollow_Second" "LoopFollow_Third")
SECRETS_LABELS=("Loop" "Trio" "LoopFollow" "Second LoopFollow" "Third LoopFollow")
SECRETS_BUNDLE_IDS=("com.%s.loopkit.Loop" "org.nightscout.%s.trio" "com.%s.LoopFollow" \
    "com.%s.LoopFollow.Second" "com.%s.LoopFollow.Third")
SECRETS_SCRIPTS=("BuildLoop.sh" "BuildTrio.sh" "BuildLoopFollow.sh" "BuildLoopFollow.sh" "BuildLoopFollow.sh")
SECRETS_UPSTREAMS=("LoopKit/LoopWorkspace" "nightscout/Trio" "loopandlearn/LoopFollow" \
    "loopandlearn/LoopFollow_Second" "loopandlearn/LoopFollow_Third")

# Sets SECRETS_FORK_BRANCHES to the default branch of the fork of each app,
#   empty when there is no fork. The browser build keeps the fork and Match-Secrets
#   in the same GitHub account or organization, so the fork is looked for there
function secrets_find_forks() {
    local response="${FASTLANE_TMP}/fork.json"
    local status i repo
    SECRETS_FORK_BRANCHES=()
    for i in "${!SECRETS_APPS[@]}"; do
        SECRETS_FORK_BRANCHES[$i]=""
        repo="${SECRETS_UPSTREAMS[$i]#*/}"
        status=$(fastlane_github_api GET "/repos/${MATCH_OWNER}/${repo}" "$response")
        if [ "$status" = "200" ] && \
            [ "$(fastlane_json "$response" "(d['source'] || {})['full_name']")" = "${SECRETS_UPSTREAMS[$i]}" ]; then
            SECRETS_FORK_BRANCHES[$i]=$(fastlane_json "$response" 'd["default_branch"]')
        fi
    done
}

function secrets_fork() {
    echo "${MATCH_OWNER}/${SECRETS_UPSTREAMS[$1]#*/}"
}

# Sets SECRETS_APP_NAMES to the App Store Connect name of each app, empty when it is not there
function secrets_find_apps() {
    local response="${FASTLANE_TMP}/apps.json"
    local status bundle_id i
    SECRETS_APP_NAMES=()
    while true; do
        status=$(fastlane_asc_get "/v1/apps?limit=200&fields%5Bapps%5D=name,bundleId" "$response")
        [ "$status" = "200" ] && break
        fastlane_input_error "Could not get your apps from App Store Connect (status ${status})" \
            "$(fastlane_asc_error_detail "$response")"
        fastlane_retry_or_exit "Try again"
    done
    for i in "${!SECRETS_APPS[@]}"; do
        bundle_id=$(printf "${SECRETS_BUNDLE_IDS[$i]}" "$TEAMID")
        SECRETS_APP_NAMES[$i]=$(fastlane_json "$response" \
            "d['data'].select { |a| a['attributes']['bundleId'] == '${bundle_id}' }.map { |a| a['attributes']['name'] }.first.to_s")
    done
}

function secrets_app_option() {
    local i=$1
    local name="${SECRETS_APP_NAMES[$i]:-new app}"
    echo "${SECRETS_LABELS[$i]} (${name}), $(secrets_fork $i) ${SECRETS_FORK_BRANCHES[$i]}"
}

function secrets_choose_app() {
    local i
    SECRETS_INDEX=""
    secrets_find_apps
    secrets_find_forks

    section_separator
    echo -e "${INFO_FONT}Choose the app to build and upload to TestFlight${NC}"
    echo -e ""
    echo -e "  The script builds the default branch of your fork of the app,"
    echo -e "    the same code the browser build with GitHub builds"
    echo -e "  The apps already in your App Store Connect account come first,"
    echo -e "    with the name they have there"
    echo -e ""
    options=()
    actions=()
    for i in "${!SECRETS_APPS[@]}"; do
        if [ -n "${SECRETS_FORK_BRANCHES[$i]}" ] && [ -n "${SECRETS_APP_NAMES[$i]}" ]; then
            options+=("$(secrets_app_option $i)")
            actions+=("SECRETS_INDEX=$i")
        fi
    done
    for i in "${!SECRETS_APPS[@]}"; do
        if [ -n "${SECRETS_FORK_BRANCHES[$i]}" ] && [ -z "${SECRETS_APP_NAMES[$i]}" ]; then
            options+=("$(secrets_app_option $i)")
            actions+=("SECRETS_INDEX=$i")
        fi
    done

    local missing=""
    for i in "${!SECRETS_APPS[@]}"; do
        if [ -z "${SECRETS_FORK_BRANCHES[$i]}" ]; then
            missing="${missing}    ${SECRETS_LABELS[$i]}: fork https://github.com/${SECRETS_UPSTREAMS[$i]}\n"
        fi
    done
    if [ -n "$missing" ]; then
        echo -e "  To build an app that is not in the list, fork it on GitHub to ${MATCH_OWNER},"
        echo -e "    where your Match-Secrets is, then choose Check again"
        echo -e "${missing}"
        options+=("Check again")
        actions+=("do_continue")
    fi
    options+=("$(exit_or_return_menu)")
    actions+=("exit_script")
    menu_select "${options[@]}" "${actions[@]}"
}

# Brings the default branch of the fork up to date, as Sync fork does on GitHub
#   Returns 1 when GitHub cannot sync it
function secrets_sync_fork() {
    local response="${FASTLANE_TMP}/sync.json"
    local fork="$(secrets_fork $SECRETS_INDEX)"
    local branch="${SECRETS_FORK_BRANCHES[$SECRETS_INDEX]}"
    local status
    echo -e "  Syncing ${fork} ${branch}..."
    status=$(fastlane_github_api POST "/repos/${fork}/merge-upstream" "$response" "{\"branch\":\"${branch}\"}")
    case "$status" in
        200)
            fastlane_input_ok "${fork} ${branch} has the latest code"
            return 0
            ;;
        409)
            fastlane_input_error "${fork} has changes that conflict with ${SECRETS_UPSTREAMS[$SECRETS_INDEX]}" \
                "Open https://github.com/${fork}, click Sync fork and choose how to handle your changes," \
                "then choose Check again"
            ;;
        *)
            fastlane_input_error "GitHub could not sync ${fork} (status ${status})" \
                "$(fastlane_json "$response" 'd["message"]')"
            ;;
    esac
    return 1
}

# Offers to sync the fork when it is behind the app it was forked from
function secrets_check_fork_is_up_to_date() {
    local response="${FASTLANE_TMP}/compare.json"
    local upstream="${SECRETS_UPSTREAMS[$SECRETS_INDEX]}"
    local fork="$(secrets_fork $SECRETS_INDEX)"
    local branch="${SECRETS_FORK_BRANCHES[$SECRETS_INDEX]}"
    local status behind
    local sync_failed=0
    while true; do
        status=$(fastlane_github_api GET "/repos/${upstream}/compare/${branch}...${MATCH_OWNER}:${branch}" "$response")
        [ "$status" = "200" ] || return
        behind=$(fastlane_json "$response" 'd["behind_by"]')
        [ -n "$behind" ] && [ "$behind" != "0" ] || return

        section_divider
        echo -e "${INFO_FONT}Your fork is ${behind} commits behind ${upstream} ${branch}${NC}"
        echo -e "  Syncing gets the latest code into ${fork} on GitHub,"
        echo -e "    as Sync fork does on the GitHub page of the fork"
        echo -e ""
        SECRETS_SYNC=""
        if [ $sync_failed -eq 0 ]; then
            options=("Sync the fork and build the latest code")
        else
            options=("Check again")
        fi
        options+=("Build ${fork} ${branch} as it is" "$(exit_or_return_menu)")
        actions=("SECRETS_SYNC=1" "SECRETS_SYNC=0" "exit_script")
        menu_select "${options[@]}" "${actions[@]}"
        [ "$SECRETS_SYNC" = "1" ] || return
        if [ $sync_failed -eq 0 ]; then
            secrets_sync_fork || sync_failed=1
        fi
    done
}

############################################################
# Check the computer and the secrets, then build the apps the user picks
############################################################

open_source_warning

section_separator
echo -e "${INFO_FONT}Build with the six secrets${NC}"
echo -e ""
echo -e "  This script builds Loop, Trio or LoopFollow on this Mac with fastlane"
echo -e "    and uploads it to TestFlight"
echo -e "  It uses the same six secrets as the browser build with GitHub,"
echo -e "    so certificates and build numbers are shared with your browser builds"
echo -e "  It builds the default branch of your fork of the app"
echo -e "    in the GitHub account or organization that has Match-Secrets"
echo -e ""
echo -e "  You need Xcode, Ruby ${FASTLANE_MIN_RUBY} or newer, and the six secrets:"
echo -e "    TEAMID, FASTLANE_KEY_ID, FASTLANE_ISSUER_ID, FASTLANE_KEY, GH_PAT and MATCH_PASSWORD"
echo -e "  If you have only GH_PAT, the script can read the others from your fork on GitHub"
echo -e "  The script checks the computer first, then each secret as you enter it"
echo -e ""
return_when_ready

fastlane_prepare_secrets

while true; do
    secrets_choose_app
    [ -n "$SECRETS_INDEX" ] || continue
    secrets_check_fork_is_up_to_date
    export FASTLANE_APP="${SECRETS_APPS[$SECRETS_INDEX]}"
    export FASTLANE_REPO_URL="https://github.com/$(secrets_fork $SECRETS_INDEX).git"
    export FASTLANE_BRANCH="${SECRETS_FORK_BRANCHES[$SECRETS_INDEX]}"
    run_script "${SECRETS_SCRIPTS[$SECRETS_INDEX]}"
    section_divider
    echo -e "${INFO_FONT}Next, you can build another app with the same secrets${NC}"
    return_when_ready
done
