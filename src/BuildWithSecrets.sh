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
SECRETS_HAS_DEV=("1" "1" "1" "0" "0")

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

function secrets_choose_app() {
    local i
    SECRETS_INDEX=""
    secrets_find_apps

    section_separator
    echo -e "${INFO_FONT}Choose the app to build and upload to TestFlight${NC}"
    echo -e ""
    echo -e "  The apps already in your App Store Connect account come first,"
    echo -e "    with the name they have there"
    echo -e "  The script helps you set up a new app before it is built"
    echo -e ""
    options=()
    actions=()
    for i in "${!SECRETS_APPS[@]}"; do
        if [ -n "${SECRETS_APP_NAMES[$i]}" ]; then
            options+=("${SECRETS_LABELS[$i]} (${SECRETS_APP_NAMES[$i]})")
            actions+=("SECRETS_INDEX=$i")
        fi
    done
    for i in "${!SECRETS_APPS[@]}"; do
        if [ -z "${SECRETS_APP_NAMES[$i]}" ]; then
            options+=("${SECRETS_LABELS[$i]} (new app)")
            actions+=("SECRETS_INDEX=$i")
        fi
    done
    options+=("$(exit_or_return_menu)")
    actions+=("exit_script")
    menu_select "${options[@]}" "${actions[@]}"
}

function secrets_choose_branch() {
    local label="${SECRETS_LABELS[$SECRETS_INDEX]}"
    FASTLANE_BRANCH="main"
    if [ "${SECRETS_HAS_DEV[$SECRETS_INDEX]}" != "1" ]; then
        return
    fi
    section_divider
    echo -e "${INFO_FONT}Choose the branch of ${label}${NC}"
    echo -e "  ${label} main is recommended"
    echo -e "  Choose dev only if you follow the development of ${label}"
    echo -e "    and are prepared to build often"
    echo -e ""
    options=("${label} main" "${label} dev" "$(exit_or_return_menu)")
    actions=("FASTLANE_BRANCH=main" "FASTLANE_BRANCH=dev" "exit_script")
    menu_select "${options[@]}" "${actions[@]}"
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
echo -e "  You do not need a fork of the app"
echo -e ""
echo -e "  You need Xcode, Ruby ${FASTLANE_MIN_RUBY} or newer, and the six secrets:"
echo -e "    TEAMID, FASTLANE_ISSUER_ID, FASTLANE_KEY_ID, FASTLANE_KEY, GH_PAT and MATCH_PASSWORD"
echo -e "  The script checks the computer first, then each secret as you enter it"
echo -e ""
return_when_ready

fastlane_prepare_secrets

while true; do
    secrets_choose_app
    secrets_choose_branch
    export FASTLANE_APP="${SECRETS_APPS[$SECRETS_INDEX]}"
    export FASTLANE_BRANCH
    run_script "${SECRETS_SCRIPTS[$SECRETS_INDEX]}"
    section_divider
    echo -e "${INFO_FONT}Next, you can build another app with the same secrets${NC}"
    return_when_ready
done
