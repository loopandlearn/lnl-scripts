#!/bin/bash # script BuildTrio.sh

############################################################
# Required parameters for any build script that uses
#   inline build_functions
############################################################

# use app_name instead of hard-coded strings
app_name="Trio"

BUILD_DIR=~/Downloads/"Build${app_name}"
USE_OVERRIDE_IN_REPO="0"
OVERRIDE_FILE="ConfigOverride.xcconfig"
DEV_TEAM_SETTING_NAME="DEVELOPER_TEAM"
TESTFLIGHT_SCHEME="Trio"
FASTLANE_BUILD_LANE="build_trio"
FASTLANE_WORKFLOW="build_trio.yml"
FASTLANE_BUNDLE_ID_FORMAT="org.nightscout.%s.trio"
FASTLANE_DOCS_IDENTIFIERS="https://triodocs.org/install/build/browser/actions/add-identifiers/"
FASTLANE_DOCS_CREATE_APP="https://triodocs.org/install/build/browser/actions/prepare-app/"

# sub modules are required
CLONE_SUB_MODULES="1"

# leave this code here, not in use now
FLAG_USE_SHA=0  # Initialize FLAG_USE_SHA to 0
FIXED_SHA=""    # Initialize FIXED_SHA with an empty string

#!inline build_functions.sh
#!inline testflight_functions.sh
#!inline fastlane_functions.sh

############################################################
# The rest of this is specific to the particular script
############################################################

# Set default values only if they haven't been defined as environment variables
: ${SCRIPT_BRANCH:="main"}

open_source_warning

############################################################
# Welcome & Branch Selection
############################################################

# when public:
URL_THIS_SCRIPT="https://github.com/nightscout/Trio.git"
URL_FOR_DISCORD="discord.triodocs.org"
URL_FOR_FACEBOOK="facebook.triodocs.org"
URL_FOR_DOCS="triodocs.org"

# Keep this for when we need a special branch name
# If not used, make this empty string and comment out the menu option
special_branch_name=""

function select_main() {
    #branch_select ${URL_THIS_SCRIPT} main
    branch_select ${URL_THIS_SCRIPT} main
}

function select_dev() {
    branch_select ${URL_THIS_SCRIPT} dev
}

function select_special_branch() {
    branch_select ${URL_THIS_SCRIPT} ${special_branch_name} ${app_name}_${special_branch_name}
}

function special_message_0.2_migration() {
    echo -e ""
    echo -e "For those who are running versions of Trio starting with 0.2,"
    echo -e "  when you build main, you will advance to a much newer version:"
    echo -e "  As part of this, you will go through an onboarding step."
    echo -e "      ${INFO_FONT} STOP NOW${NC}"
    echo -e "Read this information first, then come back and build."
    echo -e "  https://triodocs.org/configuration/migration/trio-02x-migration/"
}

function special_message_howto_build_feature_branch() {
    echo -e ""
    echo -e "For those who want to build a special feature branch, you must use"
    echo -e "  the BuildTrio script and indicate the desired branch."
    echo -e "${INFO_FONT}Make sure you join Discord; and before you build, "
    echo -e "   read about the new pump or cgm being tested in that feature branch${NC}"
    echo -e "Read this section of LoopDocs and just use BuildTrio instead of BuildLoop."
    echo -e "  https://loopkit.github.io/loopdocs/build/build-dev-mac/#build-other-branches"
}

if [ -n "$FASTLANE_APP" ]; then
    branch_select ${FASTLANE_REPO_URL} ${FASTLANE_BRANCH}
elif [ -z "$CUSTOM_BRANCH" ]; then
    while [ -z "$BRANCH" ]; do
        section_separator
        echo -e "${INFO_FONT}You are running the script to build ${app_name}${NC}"
        echo -e ""
        echo -e "  ${INFO_FONT}Welcome: You can get help for ${app_name} at:${NC}"
        echo -e "       Facebook      : ${URL_FOR_FACEBOOK}"
        echo -e "       Discord       : ${URL_FOR_DISCORD}"
        echo -e "       Documentation : ${URL_FOR_DOCS}"
        echo -e ""
        echo -e "  ${INFO_FONT}Option 1: Trio main is recommended${NC}"
        echo -e "  ${INFO_FONT}Join Discord before using dev or building a feature branch${NC}"
        special_message_0.2_migration
        special_message_howto_build_feature_branch
        echo -e ""
        echo -e "Before you continue, please ensure"
        echo -e "  you have Xcode and Xcode command line tools installed\n"

        options=(\
            "${app_name} main" \
            "${app_name} dev" \
            # "${app_name} ${special_branch_name}" \
            "$(exit_or_return_menu)")
        actions=(\
            "select_main" \
            "select_dev" \
            # "select_special_branch" \
            "exit_script")
        menu_select "${options[@]}" "${actions[@]}"
    done
else
    branch_select ${URL_THIS_SCRIPT} $CUSTOM_BRANCH
fi

############################################################
# Standard Build train
############################################################

verify_xcode_path
check_versions
clone_repo
automated_clone_download_error_check

# special build train for lightly tested commit
cd $REPO_NAME

this_dir="$(pwd)"
echo -e "In ${this_dir}"
if [ ${FLAG_USE_SHA} == 1 ]; then
    echo -e "  Checking out commit ${FIXED_SHA}\n"
    git checkout ${FIXED_SHA} --recurse-submodules --quiet
    git describe --tags --exact-match
    git rev-parse HEAD
    echo -e "Continue if no errors reported"
    return_when_ready
fi

# With the six secrets, TEAMID signs the app and match manages the profiles
if [ -z "$FASTLANE_APP" ]; then
    check_config_override_existence_offer_to_configure
    ensure_a_year
fi

############################################################
# Open Xcode or upload to TestFlight
############################################################

select_xcode_or_testflight

if [ "$TESTFLIGHT_UPLOAD" = "1" ]; then
    upload_to_testflight
elif [ "$TESTFLIGHT_UPLOAD" = "2" ]; then
    upload_to_testflight_with_secrets
else
    section_divider
    before_final_return_message
    echo -e ""
    return_when_ready
    xed . 
fi
after_final_return_message
exit_script
