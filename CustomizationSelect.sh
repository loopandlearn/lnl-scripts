#!/bin/bash # script CustomizationSelect.sh
# -----------------------------------------------------------------------------
# This file is GENERATED. DO NOT EDIT directly.
# If you want to modify this file, edit the corresponding file in the src/
# directory and then run the build script to regenerate this output file.
# -----------------------------------------------------------------------------

BUILD_DIR=~/Downloads/BuildLoop

# Customization parameters for Loop
app_name="Loop"
app_folder_name="LoopWorkspace"
OVERRIDE_FILE=LoopConfigOverride.xcconfig
DEV_TEAM_SETTING_NAME="LOOP_DEVELOPMENT_TEAM"
TESTFLIGHT_SCHEME="LoopWorkspace"


# *** Start of inlined file: inline_functions/patch_functions.sh ***

# *** Start of inlined file: inline_functions/common.sh ***
STARTING_DIR="${PWD}"

############################################################
# define some font styles and colors
############################################################

# remove special font
NC='\033[0m'
# add special font
#INFO_FONT='\033[1;36m'
INFO_FONT='\033[1m'
SUCCESS_FONT='\033[1;32m'
ERROR_FONT='\033[1;31m'

function section_divider() {
    echo -e ""
    echo -e "--------------------------------"
    echo -e ""
}

function section_separator() {
    # Clears the screen without clearing the scrollback buffer, suppressing any error messages
    echo -e "\033[2J\033[H" 2>/dev/null
    section_divider
}

function return_when_ready() {
    echo -e "${INFO_FONT}Return when ready to continue${NC}"
    read -p "" dummy
}

# Skip if this script is called from another script, then this has already been displayed
if [ "$0" != "_" ]; then
    # Inform the user about env variables set
    # Variables definition
    variables=(
        "SCRIPT_BRANCH: Indicates the lnl-scripts branch in use."
        "LOCAL_SCRIPT: Set to 1 to run scripts from the local directory."
        "FRESH_CLONE: Lets you use an existing clone (saves time)."
        "CLONE_STATUS: Can be set to 0 for success (default) or 1 for error."
        "SKIP_OPEN_SOURCE_WARNING: If set, skips the open source warning for build scripts."
        "CUSTOM_URL: Overrides the repo url."
        "CUSTOM_BRANCH: Overrides the branch used for git clone."
        "CUSTOM_MACOS_VER: Overrides the detected macOS version."
        "CUSTOM_XCODE_VER: Overrides the detected Xcode version."
        "DELETE_SELECTED_FOLDERS: Echoes folder names but does not delete them"
        "PATCH_BRANCH: Indicates the source branch for patches."
        "PATCH_REPO: Specifies the URL of the patch source repository."
        "LOCAL_PATCH_FOLDER: Defines a local directory for sourcing patches."
        "CUSTOMIZATION_DEBUG: Determines the verbosity of the customization debug output."
    )

    # Flag to check if any variable is set
    any_variable_set=false

    # Iterate over each variable
    for var in "${variables[@]}"; do
        # Split the variable name and description
        IFS=":" read -r name description <<<"$var"

        # Check if the variable is set
        if [ -n "${!name}" ]; then
            # If this is the first variable set, print the initial message
            if ! $any_variable_set; then
                section_separator
                echo -e "For your information, you are running this script in customized mode"
                echo -e "You might be using a branch other than main, and using SCRIPT_BRANCH"
                echo -e "Developers might have additional environment variables set:"
                any_variable_set=true
            fi

            # Print the variable name, value, and description
            echo "  - $name: ${!name}"
            echo "    $description"
        fi
    done
    if $any_variable_set; then
        echo
        echo "To clear the values, close this terminal and start a new one."
        echo "Sleeping for 2 sec then continuing"
        sleep 2
    fi
fi

function choose_option() {
    echo -e "Type a number from the list below and return to proceed."
    section_divider
}

function invalid_entry() {
    echo -e "\n${ERROR_FONT}Invalid option${NC}\n"
}

function do_continue() {
    :
}

function menu_select() {
    choose_option

    local options=("${@:1:$#/2}")
    local actions=("${@:$(($# + 1))/2+1}")

    while true; do
        select opt in "${options[@]}"; do
            for i in $(seq 0 $((${#options[@]} - 1))); do
                if [ "$opt" = "${options[$i]}" ]; then
                    eval "${actions[$i]}"
                    return
                fi
            done
            invalid_entry
            break
        done
    done
}

function exit_or_return_menu() {
    if [ "$0" != "_" ]; then
        # Called directly
        echo "Exit Script"
    else
        # Called from BuildSelectScript
        echo "Return to Menu"
    fi
}

function exit_script() {
    if [ "$0" != "_" ]; then
        # Called directly
        exit_message
    else
        # Called from BuildSelectScript
        exit 0
    fi
}

function exit_message() {
    section_divider
    echo -e "${INFO_FONT}Exit from Script${NC}\n"
    echo -e "  You may close the terminal"
    echo -e "or"
    echo -e "  You can press the up arrow ⬆️  on the keyboard"
    echo -e "    and return to repeat script from beginning"
    section_divider
    exit 0
}

function erase_previous_line {
    if [ -n "$TERM" ]; then
        (tput cuu1 && tput el) 2>/dev/null || true
    fi
}
# *** End of inlined file: inline_functions/common.sh ***


# *** Start of inlined file: inline_functions/testflight_functions.sh ***
############################################################
# Functions to archive the app and upload it to TestFlight
############################################################

# Required: TESTFLIGHT_SCHEME
#    Xcode scheme that is archived, set by the BuildXXX script
#    For example: TESTFLIGHT_SCHEME="LoopWorkspace"

URL_TESTFLIGHT_GROUP="https://loopkit.github.io/loopdocs/browser/tf-users/#configure-testflight-group-for-the-app"
URL_TESTFLIGHT_INSTALL="https://loopkit.github.io/loopdocs/browser/phone-install/"

function select_xcode_or_testflight() {
    # BuildWithSecrets.sh has already chosen the upload with the six secrets
    if [ -n "$FASTLANE_APP" ]; then
        TESTFLIGHT_UPLOAD=2
        return
    fi
    section_separator
    echo -e "${INFO_FONT}Choose how to install the app${NC}"
    echo -e ""
    echo -e "  Open Xcode:"
    echo -e "    Build in Xcode and install on a phone connected to this computer"
    echo -e ""
    echo -e "  Upload to TestFlight:"
    echo -e "    The script builds the app and uploads it to TestFlight"
    echo -e "    You install the app on the phone with the TestFlight app"
    echo -e "    Requires a paid Apple Developer account"
    echo -e "    TestFlight builds expire after 90 days"
    echo -e ""
    options=("Open Xcode" "Upload to TestFlight" "$(exit_or_return_menu)")
    actions=("TESTFLIGHT_UPLOAD=0" "TESTFLIGHT_UPLOAD=1" "exit_script")
    menu_select "${options[@]}" "${actions[@]}"
}

function testflight_team_id() {
    if [ -f "${OVERRIDE_FULLPATH}" ]; then
        grep "^$DEV_TEAM_SETTING_NAME" "${OVERRIDE_FULLPATH}" | tail -1 | awk -F= '{gsub(/[ \t]/, "", $2); print $2}'
    fi
}

function create_testflight_export_options() {
    local plist_file=$1
    local team_id=$(testflight_team_id)

    cat > "$plist_file" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key>
    <string>app-store-connect</string>
    <key>destination</key>
    <string>upload</string>
    <key>signingStyle</key>
    <string>automatic</string>
    <key>testFlightInternalTestingOnly</key>
    <true/>
    <key>manageAppVersionAndBuildNumber</key>
    <true/>
EOF
    if [ -n "$team_id" ]; then
        echo "    <key>teamID</key>" >> "$plist_file"
        echo "    <string>${team_id}</string>" >> "$plist_file"
    fi
    echo "</dict>" >> "$plist_file"
    echo "</plist>" >> "$plist_file"
}

function testflight_next_steps() {
    echo -e "  Apple processes the build before it shows up in TestFlight"
    echo -e "    This usually takes 5 to 30 minutes"
    echo -e ""
    echo -e "  First time only: set up an internal TestFlight group for the app"
    echo -e "    and add yourself and anyone else who will install the app"
    echo -e "    The steps are the same for every app:"
    echo -e "    ${URL_TESTFLIGHT_GROUP}"
    echo -e ""
    echo -e "  Install the app on the phone with the TestFlight app:"
    echo -e "    ${URL_TESTFLIGHT_INSTALL}"
}

function testflight_missing_app_instructions() {
    echo -e "${INFO_FONT}The app is not yet registered in App Store Connect${NC}"
    echo -e "  This is expected the first time you upload this app"
    echo -e "  The archive opens in the Xcode Organizer when you hit return"
    echo -e ""
    echo -e "  In the Organizer:"
    echo -e "    1. Select the newest archive and click Distribute App"
    echo -e "    2. Choose TestFlight Internal Only and click Distribute"
    echo -e "    3. Xcode offers to create an app record for you"
    echo -e "       The Name must be unique in the whole App Store"
    echo -e "       Add something to make it unique, for example: ${APP_NAME}-$(testflight_team_id)"
    echo -e "    4. Keep the other values and click Next until the upload starts"
    echo -e ""
    echo -e "  Future uploads from this script will not need this step"
}

function upload_to_testflight() {
    local workspace=$(ls -d *.xcworkspace 2>/dev/null | head -1)
    local testflight_dir="${LOCAL_DIR}/TestFlight"
    local archive_path="${testflight_dir}/${REPO_NAME}.xcarchive"
    local export_options="${testflight_dir}/ExportOptions.plist"
    local archive_log="${testflight_dir}/archive.log"
    local upload_log="${testflight_dir}/upload.log"

    section_separator
    if [ -z "$workspace" ]; then
        echo -e "❌ ${ERROR_FONT}No Xcode workspace found in $(pwd)${NC}"
        exit_message
    fi

    mkdir -p "${testflight_dir}"
    create_testflight_export_options "${export_options}"

    echo -e "${INFO_FONT}Building the app for TestFlight${NC}"
    echo -e "  This usually takes 10 to 30 minutes"
    echo -e "  The full build log is saved to:"
    echo -e "    ${archive_log}"
    echo -e ""
    xcodebuild archive \
        -workspace "${workspace}" \
        -scheme "${TESTFLIGHT_SCHEME}" \
        -configuration Release \
        -destination "generic/platform=iOS" \
        -archivePath "${archive_path}" \
        -allowProvisioningUpdates \
        > "${archive_log}" 2>&1
    if [ $? -ne 0 ]; then
        echo -e "❌ ${ERROR_FONT}The build failed${NC}"
        echo -e ""
        grep -E "error:" "${archive_log}" | sort -u | head -20
        echo -e ""
        echo -e "  The full build log is saved to:"
        echo -e "    ${archive_log}"
        exit_message
    fi
    echo -e "✅ ${SUCCESS_FONT}Build succeeded${NC}"
    echo -e ""

    echo -e "${INFO_FONT}Uploading the app to App Store Connect${NC}"
    echo -e ""
    xcodebuild -exportArchive \
        -archivePath "${archive_path}" \
        -exportOptionsPlist "${export_options}" \
        -exportPath "${testflight_dir}/export" \
        -allowProvisioningUpdates \
        > "${upload_log}" 2>&1
    if [ $? -eq 0 ]; then
        echo -e "✅ ${SUCCESS_FONT}Upload succeeded${NC}"
        echo -e ""
        testflight_next_steps
        return
    fi

    local distribution_logs=$(grep -o 'Created bundle at path "[^"]*"' "${upload_log}" | tail -1 | sed 's/.*"\(.*\)"/\1/')
    if [ -n "$distribution_logs" ] && \
        grep -qs "missingApp" "${distribution_logs}"/IDEDistribution*.log; then
        testflight_missing_app_instructions
        return_when_ready
        open "${archive_path}"
        echo -e ""
        echo -e "When the upload in the Organizer has finished:"
        echo -e ""
        testflight_next_steps
        return
    fi

    echo -e "❌ ${ERROR_FONT}The upload failed${NC}"
    echo -e ""
    grep -E "error:" "${upload_log}" | sort -u | head -20
    echo -e ""
    echo -e "  Common causes:"
    echo -e "    - An agreement is waiting to be accepted in App Store Connect"
    echo -e "      https://appstoreconnect.apple.com/business"
    echo -e "    - Your Apple ID is not signed in to Xcode (Xcode Settings, Accounts)"
    echo -e ""
    echo -e "  The full upload log is saved to:"
    echo -e "    ${upload_log}"
    echo -e ""
    echo -e "  You can also upload the archive from the Xcode Organizer,"
    echo -e "    which often shows a more detailed error message"
    echo -e "    Select the newest archive, click Distribute App"
    echo -e "    and choose TestFlight Internal Only"
    echo -e ""
    echo -e "The archive opens in the Xcode Organizer when you hit return"
    return_when_ready
    open "${archive_path}"
}

############################################################
# End of TestFlight functions
############################################################
# *** End of inlined file: inline_functions/testflight_functions.sh ***


# Check if both app_name and app_folder_name are set
if [ -z "$app_name" ] || [ -z "$app_folder_name" ]; then
    echo "Error: Both app_name and app_folder_name need to be set."
    exit 1
fi

# set to 1 for debug (verbose output) mode at beginning of script
# set to 2 for debug (verbose output) mode for every refresh
: ${CUSTOMIZATION_DEBUG:="0"}

: ${PATCH_BRANCH:="main"}
: ${PATCH_REPO:="https://github.com/loopandlearn/customization.git"}

REPO_NAME=$(basename "${PATCH_REPO}" .git)

# set fixed numbers for certain actions
SLEEP_TIME_AFTER_SUCCESS=1
REMOVE_CUSTOMIZATION_MENU_ITEM=40
UPDATE_CUSTOMIZATION_MENU_ITEM=45
EXIT_MENU_ITEM=50
EXIT_OPEN_XCODE_MENU_ITEM=60
EXIT_TESTFLIGHT_MENU_ITEM=70
MAX_MENU_ITEM=$EXIT_TESTFLIGHT_MENU_ITEM

one_time_flag=0

# Determines if the $0 parameter should be used as a customization
function param_zero_is_customization {
    if [[ $0 == *CustomizationSelect.sh ]] || [[ $0 == "_" ]] || [[ $0 == "/bin/bash" ]] || [[ -z $0 ]]; then
        return 1  # This means false in bash
    else
        return 0  # This means true in bash
    fi
}

function message_about_display() {
    echo -e "${INFO_FONT}You may need to scroll up to read everything${NC}"
    echo -e "${INFO_FONT} or drag corner to make terminal taller${NC}"
    echo -e "${SUCCESS_FONT}There is $SLEEP_TIME_AFTER_SUCCESS second pause for a success message${NC}"
    echo "  Do not worry if it goes by too quickly to read"
    echo -e "${INFO_FONT}Errors will be reported and script will wait for user${NC}"
    echo
    one_time_flag=1
}

warning_flag=0

function warning_message() {
    echo -e "${INFO_FONT} *** WARNING ***${NC}"
    echo -e "${INFO_FONT}Customizations are even more experimental than the released version${NC}"
    echo -e "${INFO_FONT}of ${app_name}. It is your responsibility to understand the changes${NC}"
    echo -e "${INFO_FONT}expected when you apply, remove or update one of these customizations${NC}"
    echo
    warning_flag=1
}

customization=()
folder=()
message_function=()
status=()
patch=()
clean_build=()
final_message=()
submodule=()

function add_customization() {
    customization+=("$1")
    folder+=("$2")
    message_function+=("$3")
    clean_build+=("$4")
    final_message+=("$5")
    # Optional submodule path that this customization adds to .gitmodules and
    # therefore must be fetched (cloned) after the patch is applied so that the
    # referenced Xcode project exists. Leave blank for source-only patches.
    submodule+=("$6")
}

folder_translation_from=()
folder_translation_to=()

function add_translation() {
    folder_translation_from+=("$1")
    folder_translation_to+=("$2")
}

function translate_folder() {
    local folder_name="$1"
    for i in "${!folder_translation_from[@]}"; do
        if [[ "$folder_name" == "${folder_translation_from[$i]}" ]]; then
            echo "${folder_translation_to[$i]}"
            return
        fi
    done
    echo "$folder_name"
}

function refresh_status() {
    # Status documentation
    # 0 Patch not applied (a current version of the patch is possible to apply)
    # 1 Patch applied (a current version of the patch can be reversed)
    # 2 Old version applied (an archived version of the patch can be reversed, possible upgrade)
    # 3 Patch not applicable due to conflicts (no version of the patch can be applied or reversed)
    
    # Iterate through each customization
    for ((index=0; index<${#customization[@]}; index++)); do
        if [ -z "$LOCAL_PATCH_FOLDER" ]; then
            local patch_folder="$mytmpdir/${REPO_NAME}/${folder[$index]}"
        else
            local patch_folder="$LOCAL_PATCH_FOLDER/${folder[$index]}"
        fi
        local archive_folder="$patch_folder/archive"
        
        # Initialize status as not applicable
        status[$index]=3
        patch[$index]=""

        # Check all patches in the current patch folder
        for patch_file in $(ls "$patch_folder"/*.patch | sort); do
            if [ -f "$patch_file" ]; then
                # Try to apply the patch
                if git apply --check "$patch_file" >/dev/null 2>&1; then
                    status[$index]=0
                    patch[$index]="$patch_file"
                    break
                fi

                # Try to reverse the patch
                if git apply --reverse --check "$patch_file" >/dev/null 2>&1; then
                    status[$index]=1
                    patch[$index]="$patch_file"
                    break
                fi
            fi
        done

        # If no current patch can be applied or reversed, check archived patches
        # If the current patch is not applied, there might be a reversable archived patch = upgrade
        if [ ${status[$index]} -eq 3 ] || [ ${status[$index]} -eq 0 ]; then
            for patch_file in "$archive_folder"/*.patch; do
                if [ -f "$patch_file" ]; then
                    # Try to reverse the patch
                    if git apply --reverse --check "$patch_file" >/dev/null 2>&1; then
                        status[$index]=2
                        patch[$index]="$patch_file"
                        break
                    fi
                fi
            done
        fi
    done
    if [ $CUSTOMIZATION_DEBUG -eq 2 ]; then
        debug_printout
    fi
}

function debug_printout() {
    echo "Customizations:"
    for ((index=0; index<${#customization[@]}; index++)); do
        echo "$index: ${customization[$index]}"
    done

    echo "Folders:"
    for ((index=0; index<${#folder[@]}; index++)); do
        echo "$index: ${folder[$index]}"
    done

    echo "Statuses:"
    for ((index=0; index<${#status[@]}; index++)); do
        echo "$index: ${status[$index]}"
    done

    echo "Patches:"
    for ((index=0; index<${#patch[@]}; index++)); do
        echo "$index: ${patch[$index]}"
    done
}

# Deletes the temp directory
function cleanup {
    if [ "$GITHUB_ACTIONS" != "true" ]; then
        echo "Deleting temp working directory $mytmpdir"
        rm -rf "$mytmpdir"
        erase_previous_line

        if [ $param_zero_result -eq 1 ]; then
            exit_script
        fi    
    fi
}

function display_applied_patches() {
    has_applied_patches=false
    has_updatable_patches=false
    for ((index=0; index<${#customization[@]}; index++)); do
        if [[ ${status[$index]} -eq 1 || ${status[$index]} -eq 2 ]]; then
            if [ "$has_applied_patches" = false ]; then
                echo -e "${INFO_FONT}  Currently applied customizations:${NC}"
                has_applied_patches=true
            fi
            if [[ ${status[$index]} -eq 2 ]]; then
                echo -e "     * ${customization[$index]} ${SUCCESS_FONT}(Update available)${NC}"
                has_updatable_patches=true
            else
                echo "     * ${customization[$index]}"
            fi
        fi
    done
    if [ "$has_applied_patches" = true ]; then
        echo
    fi
}

function display_unapplicable_patches() {
    has_unapplicable_patches=false
    for ((index=0; index<${#customization[@]}; index++)); do
        if [ ${status[$index]} -eq 3 ]; then
            if [ "$has_unapplicable_patches" = false ]; then
                echo -e "${INFO_FONT}  Unavailable customizations (due to conflicts):${NC}"
                has_unapplicable_patches=true
            fi
            echo "    * ${customization[$index]}"
        fi
    done
    if [ "$has_unapplicable_patches" = true ]; then
        message_incompatible
        echo
    fi
}

# Clones the submodule a customization references (reading the URL the patch
# just added to .gitmodules) so the referenced Xcode project exists. The patch
# itself only edits .gitmodules/workspace/scheme; the source must be fetched.
function fetch_customization_submodule {
    local sub_path="$1"
    [ -z "$sub_path" ] && return 0
    if [ -e "$sub_path/.git" ]; then
        return 0  # already present, nothing to do
    fi
    local sub_url
    sub_url=$(git config -f .gitmodules --get "submodule.${sub_path}.url" 2>/dev/null)
    if [ -z "$sub_url" ]; then
        echo -e "${ERROR_FONT}  Could not find URL for submodule $sub_path in .gitmodules${NC}"
        return 1
    fi
    echo -e "${INFO_FONT}  Fetching $sub_path, please wait  ...  patiently  ...${NC}"
    if git clone --quiet "$sub_url" "$sub_path"; then
        # Optional ref pin: if .gitmodules specifies a branch/tag/SHA for this
        # submodule, check it out so a customization can lock a specific version
        # (e.g. keep main on one commit while dev uses another).
        local sub_ref
        sub_ref=$(git config -f .gitmodules --get "submodule.${sub_path}.branch" 2>/dev/null)
        if [ -n "$sub_ref" ] && ! git -C "$sub_path" checkout --quiet "$sub_ref"; then
            echo -e "${ERROR_FONT}  Could not check out ref '$sub_ref' for $sub_path${NC}"
            return 1
        fi
        erase_previous_line
        return 0
    fi
    echo -e "${ERROR_FONT}  Failed to clone $sub_path from $sub_url${NC}"
    return 1
}

# Removes a submodule directory that a customization added, so that reverting
# the customization fully restores the workspace.
function remove_customization_submodule {
    local sub_path="$1"
    [ -z "$sub_path" ] && return 0
    [ -d "$sub_path" ] && rm -rf "$sub_path"
}

function apply_patch {
    local index=$1
    local patch_file="${patch[$index]}"
    local customization_name="${customization[$index]}"
    local final_message_text="${final_message[$index]}"

    if [ -f "$patch_file" ]; then
        if [ -n "$final_message_text" ]; then
            section_divider
            echo -e "${final_message_text}"
            return_when_ready
        fi
    
        if git apply --whitespace=nowarn "$patch_file"; then
            echo -e "${SUCCESS_FONT}  Customization $customization_name applied successfully${NC}"
            if [ -n "${submodule[$index]}" ]; then
                fetch_customization_submodule "${submodule[$index]}" || return_when_ready
            fi
            if [ "${clean_build[$index]}" == "1" ]; then
                echo -e "${INFO_FONT}  Cleaning build folder, please wait  ...  patiently  ...${NC}"
                xcodebuild -quiet -workspace "${workingdir}/LoopWorkspace.xcworkspace" -scheme LoopWorkspace clean 2>/dev/null
            fi
            sleep $SLEEP_TIME_AFTER_SUCCESS
        else
            echo -e "${ERROR_FONT}  Failed to apply customization $customization_name${NC}"
            return_when_ready
        fi
    else
        echo -e "${ERROR_FONT}  Patch file for customization $customization_name not available${NC}"
        return_when_ready
    fi
    refresh_status
}

function apply_patch_command_line {
    local index=$1
    local patch_file="${patch[$index]}"
    local customization_name="${customization[$index]}"
    if [ -f "$patch_file" ]; then
        if git apply --whitespace=nowarn "$patch_file"; then
            echo -e "${SUCCESS_FONT}  Customization $customization_name applied successfully${NC}"
            if [ -n "${submodule[$index]}" ]; then
                fetch_customization_submodule "${submodule[$index]}" || exit 1
            fi
        else
            echo -e "${ERROR_FONT}  Failed to apply customization $customization_name${NC}"
            exit 1
        fi
    else
        echo -e "${ERROR_FONT}  Patch file for customization $customization_name not available${NC}"
        exit 1
    fi
    refresh_status
}

function revert_patch {
    local index=$1
    local patch_file="${patch[$index]}"
    local customization_name="${customization[$index]}"
    local final_message_text="${final_message[$index]}"
    
    if [ -f "$patch_file" ]; then
        if [ -n "$final_message_text" ]; then
            section_divider
            echo -e "$final_message_text"
            return_when_ready
        fi
        
        if git apply --whitespace=nowarn --reverse "$patch_file"; then
            echo -e "${SUCCESS_FONT}  Customization $customization_name reverted successfully${NC}"
            if [ -n "${submodule[$index]}" ]; then
                remove_customization_submodule "${submodule[$index]}"
            fi
            if [ "${clean_build[$index]}" == "1" ]; then
                echo -e "${INFO_FONT}  Cleaning build folder, please wait  ...  patiently  ...${NC}"
                xcodebuild -quiet -workspace "${workingdir}/LoopWorkspace.xcworkspace" -scheme LoopWorkspace clean 2>/dev/null
            fi
            sleep $SLEEP_TIME_AFTER_SUCCESS
        else
            echo -e "${ERROR_FONT}  Failed to revert customization $customization_name${NC}"
            return_when_ready
        fi
    else
        echo -e "${ERROR_FONT}  Patch file for customization $customization_name does not exist${NC}"
        return_when_ready
    fi
    refresh_status
}

function download_patches {
    echo "Creating temporary folder"
    workingdir=$PWD
    mytmpdir=$(mktemp -d)

    # Check if tmp dir was created
    if [[ ! "$mytmpdir" || ! -d "$mytmpdir" ]]; then
        echo "Could not create temporary folder"
        exit 1
    fi
    erase_previous_line

    # Register the cleanup function to be called on the EXIT signal
    trap cleanup EXIT

    if [ -z "$LOCAL_PATCH_FOLDER" ]; then
        echo -e "${INFO_FONT}Downloading customizations, please wait  ...  patiently  ...${NC}"
        cd $mytmpdir
        git clone --quiet --branch=$PATCH_BRANCH $PATCH_REPO
        clone_exit_status=$?
        if [ $clone_exit_status -eq 0 ]; then
            erase_previous_line
            cd $workingdir
        else
            echo -e "❌ ${ERROR_FONT}An error occurred during download. Please investigate the issue.${NC}"
            exit 1
        fi
    fi

    refresh_status
    if [ $CUSTOMIZATION_DEBUG -eq 1 ]; then
        debug_printout
    fi
}

# Uploads the app in the current folder to TestFlight
#   requires TESTFLIGHT_SCHEME, OVERRIDE_FILE and DEV_TEAM_SETTING_NAME
function customization_upload_to_testflight() {
    APP_NAME="${app_name}"
    REPO_NAME="${app_folder_name}"
    LOCAL_DIR="$(dirname "$PWD")"
    OVERRIDE_FULLPATH="$(dirname "$LOCAL_DIR")/${OVERRIDE_FILE}"

    if [ -z "$(testflight_team_id)" ]; then
        section_separator
        echo -e "❌ ${ERROR_FONT}No development team found for automatic signing${NC}"
        echo -e "  Expected ${DEV_TEAM_SETTING_NAME} in:"
        echo -e "    ${OVERRIDE_FULLPATH}"
        echo -e "  Build ${app_name} with the Build Select Script to set up automatic signing"
        echo -e ""
        return_when_ready
        return
    fi

    trap - EXIT
    rm -rf "$mytmpdir"
    upload_to_testflight
    exit_script
}

function patch_menu {
    section_separator
    echo -e "${INFO_FONT}${app_name} Customization Select Script${NC}"

    cd "$STARTING_DIR"

    if [ "$(basename "$PWD")" != "${app_folder_name}" ]; then
        target_dir=$(find ${BUILD_DIR/#\~/$HOME} -maxdepth 1 -type d -name "${app_name}*" -exec [ -d "{}"/${app_folder_name} ] \; -print 2>/dev/null | xargs -I {} stat -f "%m %N" {} | sort -rn | head -n 1 | awk -v app_folder="${app_folder_name}" '{print $2"/"app_folder}')
        if [ -z "$target_dir" ]; then
            echo -e "${ERROR_FONT}Error: No folder containing ${app_folder_name} found in${NC}"
            echo "    $BUILD_DIR"
        else
            cd "$target_dir"
        fi
    fi

    # Verify current folder
    if [ "$(basename "$PWD")" = "${app_folder_name}" ]; then
        download_patches
        echo

        ### repeating menu start here:
        while true; do
            echo -e "${INFO_FONT}Directory where customizations will be applied:${NC}"
            echo -e "${INFO_FONT}  ${workingdir/$HOME/~}${NC}"
            echo

            display_applied_patches
            display_unapplicable_patches

            message_generic

            for ((index=0; index<${#customization[@]}; index++)); do
                if [ ${status[$index]} -eq 0 ]; then
                    printf "%4d) %s\n" $((index+1)) "${customization[$index]}"
                    if [ -n "${message_function[$index]}" ]; then
                        eval "${message_function[$index]}"
                    fi
                fi
            done

            echo -e "--------------------------------"

            if [ "$has_applied_patches" = true ]; then
                echo "  $REMOVE_CUSTOMIZATION_MENU_ITEM) Remove a customization"
            fi
            if [ "$has_updatable_patches" = true ]; then
                echo -e "${SUCCESS_FONT}  $UPDATE_CUSTOMIZATION_MENU_ITEM) Update a customization${NC}"
            fi

            echo "  $EXIT_MENU_ITEM) $(exit_or_return_menu)"
            echo "  $EXIT_OPEN_XCODE_MENU_ITEM) $(exit_or_return_menu) and open Xcode"
            echo "  $EXIT_TESTFLIGHT_MENU_ITEM) $(exit_or_return_menu) and upload to TestFlight"
            echo

            if [ $one_time_flag -eq 0 ]; then
                message_about_display
            fi
            if [ $warning_flag -eq 0 ]; then
                warning_message
            fi
            read -p "Enter your choice: " choice
            if [[ $choice =~ ^[0-9]+$ && $choice -ge 1 && $choice -le $MAX_MENU_ITEM ]]; then
                if [[ $choice -le ${#customization[@]} ]]; then
                    index=$(($choice-1))
                    if [ ${status[$index]} -eq 0 ]; then
                        apply_patch "$index";
                    else
                        echo -e "${ERROR_FONT}Your selection of $choice is not valid${NC}"
                        return_when_ready
                    fi
                elif [[ $choice -eq $REMOVE_CUSTOMIZATION_MENU_ITEM ]]; then
                    section_separator
                    echo -e "${INFO_FONT}Select a customization to remove:${NC}"

                    for ((index=0; index<${#customization[@]}; index++)); do
                        if [ ${status[$index]} -eq 1 ]; then
                            echo "$((${index}+1))) ${customization[$index]}"
                        fi
                    done

                    echo "*) Any other key will exit to last menu"
                    read -p "Enter your choice: " choice
                    if [[ $choice =~ ^[0-9]+$ && $choice -ge 1 && $choice -le ${#customization[@]} ]]; then
                        index=$(($choice-1))
                        if [ ${status[$index]} -eq 1 ]; then
                            revert_patch "$index";
                        else
                            echo -e "${ERROR_FONT}Your selection of $choice is not valid${NC}"
                            return_when_ready
                        fi
                    fi
                elif [[ $choice -eq $UPDATE_CUSTOMIZATION_MENU_ITEM ]]; then
                    section_separator
                    echo -e "${INFO_FONT}Select a customization to update:${NC}"

                    for ((index=0; index<${#customization[@]}; index++)); do
                        if [ ${status[$index]} -eq 2 ]; then
                            echo "$((${index}+1))) ${customization[$index]}"
                        fi
                    done

                    echo "*) Any other key will exit to last menu"
                    read -p "Enter your choice: " choice
                    if [[ $choice =~ ^[0-9]+$ && $choice -ge 1 && $choice -le ${#customization[@]} ]]; then
                        index=$(($choice-1))
                        if [ ${status[$index]} -eq 2 ]; then
                            echo "First reverse older version"
                            revert_patch "$index";
                            echo "Now apply newer version"
                            apply_patch "$index";
                            return_when_ready
                        else
                            echo -e "${ERROR_FONT}Your selection of $choice is not valid${NC}"
                            return_when_ready
                        fi
                    fi
                elif [[ $choice -eq $EXIT_MENU_ITEM ]]; then
                    exit 0
                elif [[ $choice -eq $EXIT_OPEN_XCODE_MENU_ITEM ]]; then
                    echo -e "${INFO_FONT}Starting Xcode, please wait...${NC}"
                    xed .
                    exit 0
                elif [[ $choice -eq $EXIT_TESTFLIGHT_MENU_ITEM ]]; then
                    customization_upload_to_testflight
                else
                    echo -e "${ERROR_FONT}Your choice of $choice is invalid${NC}"
                    return_when_ready
                fi
            else
                echo
                echo -e "${ERROR_FONT}Your choice of $choice is invalid${NC}"
                return_when_ready
            fi            
            section_separator
        done
    else
        exit 1
    fi
}

function patch_command_line {
    section_separator
    echo -e "${INFO_FONT}${app_name} Customization Select Script${NC}"

    cd "$STARTING_DIR"

    if [ "$(basename "$PWD")" != "${app_folder_name}" ]; then
        target_dir=$(find ${BUILD_DIR/#\~/$HOME} -maxdepth 1 -type d -name "${app_name}*" -exec [ -d "{}"/${app_folder_name} ] \; -print 2>/dev/null | xargs -I {} stat -f "%m %N" {} | sort -rn | head -n 1 | awk '{print $2"/${app_folder_name}"}')
        if [ -z "$target_dir" ]; then
            echo -e "${ERROR_FONT}Error: No folder containing ${app_folder_name} found in${NC}"
            echo "    $BUILD_DIR"
            exit 1
        else
            cd "$target_dir"
        fi
    fi

    # Verify current folder
    if [ "$(basename "$PWD")" = "${app_folder_name}" ]; then
        download_patches
        echo -e "${INFO_FONT}Directory where customizations will be applied:${NC}"
        echo -e "${INFO_FONT}  ${workingdir/$HOME/~}${NC}"
        echo

        for arg in "$@"
        do
            arg=$(translate_folder "$arg")

            found=false
            for i in "${!folder[@]}"
            do
                if [[ "${folder[$i]}" == "$arg" ]]
                then
                    apply_patch_command_line "$i"
                    found=true
                    break
                fi
            done

            if ! $found
            then
                echo -e "${ERROR_FONT}  Unknown customization $arg${NC}"
                exit 1
            fi
        done
    else
        exit 1
    fi
}
# *** End of inlined file: inline_functions/patch_functions.sh ***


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
# *** End of inlined file: src/CustomizationSelect.sh ***

