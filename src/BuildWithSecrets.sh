#!/bin/bash # script BuildWithSecrets.sh

#!inline common.sh
#!inline build_warning.sh
#!inline run_script.sh
#!inline fastlane_functions.sh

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

# Tells the user when the fork is behind the app it was forked from
function secrets_check_fork_is_up_to_date() {
    local response="${FASTLANE_TMP}/compare.json"
    local upstream="${SECRETS_UPSTREAMS[$SECRETS_INDEX]}"
    local branch="${SECRETS_FORK_BRANCHES[$SECRETS_INDEX]}"
    local status behind
    status=$(fastlane_github_api GET "/repos/${upstream}/compare/${branch}...${MATCH_OWNER}:${branch}" "$response")
    [ "$status" = "200" ] || return
    behind=$(fastlane_json "$response" 'd["behind_by"]')
    [ -n "$behind" ] && [ "$behind" != "0" ] || return

    section_divider
    echo -e "${INFO_FONT}Your fork is ${behind} commits behind ${upstream} ${branch}${NC}"
    echo -e "  To build the latest version, open https://github.com/$(secrets_fork $SECRETS_INDEX)"
    echo -e "    click Sync fork, then Update branch, and choose Check again"
    echo -e ""
    options=("Check again" "Build $(secrets_fork $SECRETS_INDEX) ${branch} as it is" "$(exit_or_return_menu)")
    actions=("SECRETS_CHECK_AGAIN=1" "SECRETS_CHECK_AGAIN=0" "exit_script")
    menu_select "${options[@]}" "${actions[@]}"
    if [ "$SECRETS_CHECK_AGAIN" = "1" ]; then
        secrets_check_fork_is_up_to_date
    fi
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
echo -e "    TEAMID, FASTLANE_ISSUER_ID, FASTLANE_KEY_ID, FASTLANE_KEY, GH_PAT and MATCH_PASSWORD"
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
