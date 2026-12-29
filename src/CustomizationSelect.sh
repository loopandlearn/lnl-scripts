#!/bin/bash # script CustomizationSelect.sh

BUILD_DIR=~/Downloads/BuildLoop

# Customization parameters for Loop
app_name="Loop"
app_folder_name="LoopWorkspace"
OVERRIDE_FILE=LoopConfigOverride.xcconfig
DEV_TEAM_SETTING_NAME="LOOP_DEVELOPMENT_TEAM"
TESTFLIGHT_SCHEME="LoopWorkspace"

#!inline patch_functions.sh

############################################################
# The rest of this is specific to the particular script
############################################################

message_incompatible_count=0

# this is always used - it is the introductory message - it can be blank
# it comes before any customizations are presented
function message_generic() {
    echo "  These Customizations are documented on the Loop and Learn web site"
    echo "        https://www.loopandlearn.org/custom-code#custom-list"
    echo
}

# this is always used - it is the incompatible patches message - it can be blank
function message_incompatible() {
    :
}

# This section contains optional messages used for some of the customization lines
#   In order for optional messages to appear when added to the add_customization line
#   must use printf

function message_to_add_blank_line() {
    printf "\n"
}

function message_for_profiles() {
    printf "        This feature enables save and restore of named profiles\n"
    printf "          https://www.loopandlearn.org/loop-features-in-development#profiles\n"
}

function message_for_basal_lock() {
    printf "        Enables override of Loop behavior for high glucose\n"
    printf "          https://www.loopandlearn.org/loop-features-in-development#basal-lock\n\n"
}

function message_for_negative_insulin() {
    printf "        Add a new model that mitigates accumulated negative insulin\n"
    printf "          https://www.loopandlearn.org/loop-features-in-development#negative-insulin\n\n"
}

function message_for_remote_window() {
    printf "        Accept remote boluses and carbs for up to 12 minutes, and refuse a command when\n"
    printf "          insulin or carbs were added that the sender had not seen\n"
    printf "        The 12 minutes need a LoopFollow version that supports this; others keep 5 minutes\n"
    printf "            https://www.loopandlearn.org/loop-features-in-development#remote-window\n\n"
}

function message_for_remote_carb_edit() {
    printf "        Let LoopFollow delete or edit carb entries Loop created within the last 24 hours\n"
    printf "        Requires the LoopFollow remote carb edit feature and LoopFollow's own APNS credentials\n"
    printf "          https://www.loopandlearn.org/custom-code#custom-list\n\n"
}

function message_for_remote_carb_bolus() {
    printf "        Let LoopFollow send carbs and have Loop give the bolus it recommends for them\n"
    printf "        Loop gives at most the carbs divided by the carb ratio, and never more than the\n"
    printf "          limit sent with the command or the Maximum Bolus; off until enabled in the\n"
    printf "          Nightscout service settings\n"
    printf "        Includes Remote Window with Duplicate Guard: if that one is applied,\n"
    printf "          remove it before applying this one\n"
    printf "        Requires a LoopFollow version that supports this\n"
    printf "          https://github.com/loopandlearn/customization/tree/main/remote_carb_bolus\n\n"
}

function message_for_xdrip() {
    printf "        Add xDrip4iOS as a CGM source for Loop using a shared App Group\n"
    printf "        Applying this also clones the xdrip-client-swift plugin into the workspace\n"
    printf "          https://www.loopandlearn.org/custom-code#custom-list\n\n"
}

function message_for_cgm_sensor_notes() {
    printf "        Upload Dexcom G6/G7 sensor states without reliable glucose\n"
    printf "          (warmup, failure, expiry, noise, ...) to Nightscout as Note treatments\n"
    printf "          https://www.loopandlearn.org/custom-code#custom-list\n\n"
}

# list patches in this order with args:
#   User facing information for option
#   Folder name in the patch repo
#   (Optional) message function shown prior to option
#   (Optional) clean_build flag ("1" to clean the build folder)
#   (Optional) final_message shown (with a pause) before applying
#   (Optional) submodule path to clone after the patch is applied

add_customization "Increase Future Carbs Limit to 4 hours" "future_carbs_4h"
add_customization "Modify Carb Warning & Limit: Low Carb to 49 & 99" "low_carb_limit"
add_customization "Modify Carb Warning & Limit: High Carb to 201 & 300" "high_carb_limit"
add_customization "Disable Authentication Requirement" "no_auth" "message_to_add_blank_line"

add_customization "(Not needed with dev) Override Insulin Needs Picker (50% to 200%, steps of 5%)" "override_sens"
add_customization "(Included in dev) Add now line to charts" "now_line"
add_customization "(Not compatible with dev) Modify Logo to include LnL icon" "lnl_icon"
add_customization "(Included in dev) Remove Loop Title on Watch App" "watch_title"
add_customization "2 hour Absorption Time for Lollipop" "2hlollipop" "message_to_add_blank_line"

add_customization "(Included in dev) Display 2 Days of Meal History" "meal_days"
add_customization "(Not compatible with dev) Display a Week of Meal History (Slow after Restart)" "meal_week" "message_to_add_blank_line"
add_customization "(Included in dev) Report CGM Sensor Status to Nightscout" "cgm_sensor_notes" "message_for_cgm_sensor_notes"

add_customization "Profile Save & Load" "profiles" "message_for_profiles"
add_customization "Basal Lock" "basal_lock" "message_for_basal_lock" "1"
add_customization "Negative Insulin Damper" "negative_insulin" "message_for_negative_insulin"

add_customization "Remote Window with Duplicate Guard" "remote_window" "message_for_remote_window"
add_customization "Remote Carb Delete and Edit from LoopFollow" "remote_carb_edit" "message_for_remote_carb_edit"
add_customization "Remote Carbs with Recommended Bolus from LoopFollow" "remote_carb_bolus" "message_for_remote_carb_bolus"

# xdrip_cgm adds the xdrip-client-swift submodule, so the 6th arg tells the
# script to clone it after the patch is applied
add_customization "Add xDrip4iOS as a CGM (clones xdrip-client-swift)" "xdrip_cgm" "message_for_xdrip" "" "" "xdrip-client-swift"

add_translation "2002" "profiles"

param_zero_is_customization
param_zero_result=$?

if [ $param_zero_result -eq 0 ]; then
    patch_command_line $0 "$@"
elif [ $# -gt 0 ] && [ -n "$1" ]; then
    patch_command_line "$@"
else
    if [ "$GITHUB_ACTIONS" != "true" ]; then
        patch_menu
    else
        echo -e "${ERROR_FONT}  Customization in Browser Build executed without parameters, check that there is no empty line after CustomizationSelect.sh.{NC}"
        exit 1
    fi
fi