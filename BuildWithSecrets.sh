#!/bin/bash # script BuildWithSecrets.sh
# -----------------------------------------------------------------------------
# This file is GENERATED. DO NOT EDIT directly.
# If you want to modify this file, edit the corresponding file in the src/
# directory and then run the build script to regenerate this output file.
# -----------------------------------------------------------------------------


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


# *** Start of inlined file: inline_functions/build_warning.sh ***
############################################################
# warning used by all scripts that build an app
############################################################

function open_source_warning() {
    # Skip open source warning if opted out using env variable or this script is run from another script
    if [ "${SKIP_OPEN_SOURCE_WARNING}" = "1" ] || [ "$0" = "_" ]; then return; fi

    local documentation_link="${1:-}"

    section_separator

    echo -e "${INFO_FONT}*** IMPORTANT ***${NC}\n"
    echo -e "This project is:"
    echo -e "${INFO_FONT}  Open Source software"
    echo -e "  Not \"approved\" for therapy${NC}"
    echo -e ""
    echo -e "  You take full responsibility when you build"
    echo -e "  or run an open source app, and"
    echo -e "  ${INFO_FONT}you do so at your own risk.${NC}"
    echo -e ""
    echo -e "To increase (decrease) font size"
    echo -e "  Hold down the CMD key and hit + (-)"
    echo -e "\n${INFO_FONT}By typing 1 and ENTER, you indicate you understand"
    echo -e "\n--------------------------------\n${NC}"

    options=("Agree" "Cancel")
    select opt in "${options[@]}"; do
        case $opt in
        "Agree")
            break
            ;;
        "Cancel")
            echo -e "\n${INFO_FONT}User did not agree to terms of use.${NC}\n\n"
            exit_script
            ;;
        *)
            echo -e "\n${INFO_FONT}User did not agree to terms of use.${NC}\n\n"
            invalid_entry
            exit_script
            ;;
        esac
    done

    # Warning has been issued
    SKIP_OPEN_SOURCE_WARNING=1

    echo -e "${NC}\n\n\n\n"
}
# *** End of inlined file: inline_functions/build_warning.sh ***


# *** Start of inlined file: inline_functions/run_script.sh ***
# The function fetches and executes a script either from LnL GitHub repository
# or from the current local directory (if LOCAL_SCRIPT is set to "1").
# The script is executed with "_" as parameter $0, telling the script that it is
# run from within the ecosystem of LnL.
# run_script accepts two parameters:
#   1. script_name: The name of the script to be executed.
#   2. extra_arg (optional): An additional argument to be passed to the script.
# If the script fails to execute, the function prints an error message and terminates
# the entire shell script with a non-zero status code.
run_script() {
    local script_name=$1
    local extra_arg=$2
    echo -e "\n--------------------------------\n"
    echo -e "Executing Script: $script_name"
    echo -e "\n--------------------------------\n"

    if [[ ${LOCAL_SCRIPT:-0} -eq 0 ]]; then
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/loopandlearn/lnl-scripts/$SCRIPT_BRANCH/$script_name)" _ "$extra_arg"
    else
        /bin/bash -c "$(cat $script_name)" _ "$extra_arg"
    fi

    if [ $? -ne 0 ]; then
        echo "Error: Failed to execute $script_name"
        exit 1
    fi
}
# *** End of inlined file: inline_functions/run_script.sh ***


# *** Start of inlined file: inline_functions/fastlane_functions.sh ***
############################################################
# Functions to build the app with fastlane and the six secrets
#   used by the browser build, and upload it to TestFlight
############################################################

# BuildWithSecrets.sh checks the computer and the secrets, lets the user pick the app,
#   and runs the BuildXXX script of that app with the secrets exported and with
#   FASTLANE_APP, FASTLANE_REPO_URL and FASTLANE_BRANCH set to the default branch
#   of the user's fork. The BuildXXX script then downloads the fork
#   and calls upload_to_testflight_with_secrets
#
# Variables set by the BuildXXX script:
#
# Required: FASTLANE_BUILD_LANE
#    fastlane lane that builds the app
#    For example: FASTLANE_BUILD_LANE="build_loop"
#
# Required: FASTLANE_BUNDLE_ID_FORMAT
#    bundle identifier of the app, with %s for the Team ID
#    For example: FASTLANE_BUNDLE_ID_FORMAT="com.%s.loopkit.Loop"
#
# Required: FASTLANE_DOCS_IDENTIFIERS, FASTLANE_DOCS_CREATE_APP
#    documentation for the browser build steps of this app
#
# Optional: FASTLANE_WORKFLOW
#    file name of the build workflow in the app repository
#    Its Customize step is applied before the build, and for Trio
#    its DEV_BRANCH_WARNING_DISABLED variable
#    For example: FASTLANE_WORKFLOW="build_loop.yml"

FASTLANE_MIN_RUBY="3.3"
FASTLANE_KEYCHAIN_SERVICE="lnl-build-secrets"
FASTLANE_SECRET_NAMES="TEAMID FASTLANE_ISSUER_ID FASTLANE_KEY_ID FASTLANE_KEY GH_PAT MATCH_PASSWORD MATCH_OWNER"
URL_ASC_API_KEYS="https://appstoreconnect.apple.com/access/integrations/api"
URL_GITHUB_TOKENS="https://github.com/settings/tokens"

############################################################
# Prerequisites
############################################################

function fastlane_ruby_is_new_enough() {
    ruby -e "exit(Gem::Version.new(RUBY_VERSION) >= Gem::Version.new('${FASTLANE_MIN_RUBY}'))" >/dev/null 2>&1
}

function fastlane_use_homebrew_ruby() {
    # Homebrew does not put its Ruby on the PATH, macOS has an older Ruby there
    local dir
    fastlane_ruby_is_new_enough && return
    for dir in /opt/homebrew/opt/ruby/bin /usr/local/opt/ruby/bin; do
        if [ -x "${dir}/ruby" ]; then
            PATH="${dir}:${PATH}"
            fastlane_ruby_is_new_enough && return
        fi
    done
}

function fastlane_check_prerequisites() {
    local missing=0
    local tool

    section_separator
    echo -e "${INFO_FONT}Checking that this computer has what fastlane needs${NC}"
    echo -e ""

    if xcodebuild -version >/dev/null 2>&1; then
        echo -e "  ✅ $(xcodebuild -version | head -1)"
    else
        missing=1
        echo -e "  ❌ ${ERROR_FONT}Xcode cannot build from the command line${NC}"
        echo -e "     Open Xcode once and accept the license, or run:"
        echo -e "       sudo xcodebuild -license accept"
    fi

    for tool in git curl openssl security xxd; do
        if ! command -v $tool >/dev/null 2>&1; then
            missing=1
            echo -e "  ❌ ${ERROR_FONT}${tool} is missing${NC}"
            echo -e "     Install the Xcode command line tools with: xcode-select --install"
        fi
    done

    fastlane_use_homebrew_ruby
    if ! command -v ruby >/dev/null 2>&1; then
        missing=1
        echo -e "  ❌ ${ERROR_FONT}Ruby is missing${NC}"
        fastlane_ruby_instructions
    elif ! fastlane_ruby_is_new_enough; then
        missing=1
        echo -e "  ❌ ${ERROR_FONT}Ruby $(ruby -e 'print RUBY_VERSION') is too old, fastlane needs ${FASTLANE_MIN_RUBY} or newer${NC}"
        fastlane_ruby_instructions
    else
        echo -e "  ✅ Ruby $(ruby -e 'print RUBY_VERSION') ($(command -v ruby))"
        if command -v bundle >/dev/null 2>&1; then
            echo -e "  ✅ Bundler $(bundle --version 2>/dev/null | awk '{print $NF}')"
        else
            missing=1
            echo -e "  ❌ ${ERROR_FONT}Bundler is missing${NC}"
            echo -e "     Install it with: gem install bundler"
        fi
    fi

    if [ $missing -ne 0 ]; then
        echo -e ""
        echo -e "Install what is missing, then run this script again"
        exit_message
    fi
    echo -e "  ✅ git, curl, openssl"
}

function fastlane_ruby_instructions() {
    echo -e "     The Ruby that comes with macOS is too old for fastlane"
    echo -e "     Install a newer Ruby with Homebrew:"
    echo -e "       1. Install Homebrew from https://brew.sh"
    echo -e "       2. In a new terminal, run: brew install ruby"
    echo -e "     This script finds the Ruby from Homebrew by itself"
}

function fastlane_install() {
    if [ ! -f Gemfile ]; then
        echo -e "❌ ${ERROR_FONT}This version of ${FASTLANE_APP_NAME} has no Gemfile, so it cannot be built with fastlane${NC}"
        exit_message
    fi
    echo -e ""
    echo -e "${INFO_FONT}Installing fastlane for ${FASTLANE_APP_NAME}${NC}"
    echo -e "  The first time this takes a few minutes"
    if ! bundle install > "${FASTLANE_LOG_DIR}/bundle_install.log" 2>&1; then
        echo -e "❌ ${ERROR_FONT}fastlane could not be installed${NC}"
        echo -e ""
        tail -15 "${FASTLANE_LOG_DIR}/bundle_install.log"
        echo -e ""
        echo -e "  The full log is saved to:"
        echo -e "    ${FASTLANE_LOG_DIR}/bundle_install.log"
        exit_message
    fi
    echo -e "✅ ${SUCCESS_FONT}fastlane is installed${NC}"
}

############################################################
# Input helpers
############################################################

function fastlane_trim() {
    local value="$1"
    value="${value#"${value%%[![:space:]]*}"}"
    value="${value%"${value##*[![:space:]]}"}"
    printf '%s' "$value"
}

# The terminal input has closed, so no answer can come
function fastlane_end_of_input() {
    if [ -z "$1" ]; then
        echo -e ""
        exit_message
    fi
}

# Sets FASTLANE_INPUT; an empty answer gives the default
function fastlane_prompt() {
    local label="$1"
    local default="$2"
    local answer
    if [ -n "$default" ]; then
        read -r -p "  ${label} [${default}]: " answer || fastlane_end_of_input "$answer"
    else
        read -r -p "  ${label}: " answer || fastlane_end_of_input "$answer"
    fi
    answer=$(fastlane_trim "$answer")
    FASTLANE_INPUT="${answer:-$default}"
}

# Sets FASTLANE_INPUT without showing what is typed or pasted
function fastlane_prompt_hidden() {
    local label="$1"
    local answer
    read -r -s -p "  ${label}: " answer || fastlane_end_of_input "$answer"
    echo -e ""
    FASTLANE_INPUT=$(fastlane_trim "$answer")
}

function fastlane_masked() {
    local value="$1"
    if [ ${#value} -le 8 ]; then
        printf '%s characters' "${#value}"
    else
        printf '%s…%s (%s characters)' "${value:0:4}" "${value: -4}" "${#value}"
    fi
}

function fastlane_input_error() {
    echo -e "  ❌ ${ERROR_FONT}$1${NC}"
    shift
    local line
    for line in "$@"; do
        echo -e "     $line"
    done
    echo -e ""
}

function fastlane_input_ok() {
    echo -e "  ✅ $1"
    echo -e ""
}

# Prints the value of a Ruby expression on the parsed JSON in file $1, d is the JSON
function fastlane_json() {
    ruby -rjson -e 'd = JSON.parse(File.read(ARGV[0])) rescue exit(1); v = eval(ARGV[1]) rescue nil; print v.is_a?(Array) ? v.join(" ") : v.to_s' "$1" "$2" 2>/dev/null
}

############################################################
# App Store Connect and GitHub
############################################################

function fastlane_base64url() {
    base64 | tr -d '=\n' | tr '+/' '-_'
}

function fastlane_asc_token() {
    local now=$(date +%s)
    local header=$(printf '{"alg":"ES256","kid":"%s","typ":"JWT"}' "$FASTLANE_KEY_ID" | fastlane_base64url)
    local payload=$(printf '{"iss":"%s","iat":%d,"exp":%d,"aud":"appstoreconnect-v1"}' \
        "$FASTLANE_ISSUER_ID" "$now" $((now + 600)) | fastlane_base64url)
    # openssl signs in DER; a JWT needs the raw 32-byte r and s values
    local signature=$(printf '%s' "${header}.${payload}" \
        | openssl dgst -sha256 -sign <(printf '%s\n' "$FASTLANE_KEY") 2>/dev/null \
        | openssl asn1parse -inform DER 2>/dev/null \
        | awk -F: '/INTEGER/ { v = $NF; while (length(v) < 64) v = "0" v; print substr(v, length(v) - 63) }' \
        | tr -d '\n' | xxd -r -p | fastlane_base64url)
    printf '%s' "${header}.${payload}.${signature}"
}

# Usage: fastlane_asc_get path output_file; prints the HTTP status
function fastlane_asc_get() {
    printf 'header = "Authorization: Bearer %s"\n' "$(fastlane_asc_token)" \
        | curl -s -K - -o "$2" -w '%{http_code}' "https://api.appstoreconnect.apple.com$1"
}

# Usage: fastlane_github_api method path output_file [json_data]; prints the HTTP status
function fastlane_github_api() {
    local data=()
    [ -n "$4" ] && data=(--data "$4")
    printf 'header = "Authorization: token %s"\n' "$GH_PAT" \
        | curl -s -K - -X "$1" -H "Accept: application/vnd.github+json" \
            -D "${3}.headers" -o "$3" -w '%{http_code}' "${data[@]}" "https://api.github.com$2"
}

function fastlane_asc_error_detail() {
    fastlane_json "$1" 'd["errors"][0]["detail"]'
}

############################################################
# The secrets, one at a time
############################################################

function fastlane_secrets_intro() {
    section_separator
    echo -e "${INFO_FONT}Enter the six secrets${NC}"
    echo -e ""
    echo -e "  These are the same secrets you use to build in a browser with GitHub"
    echo -e "  Each secret is checked as soon as you enter it"
    echo -e "  If you do not have them yet, see:"
    echo -e "    Loop:       https://loopkit.github.io/loopdocs/browser/secrets/"
    echo -e "    Trio:       https://triodocs.org/install/build/browser/intro-secrets/"
    echo -e "    LoopFollow: https://loopfollowdocs.org/build/lf-browser-build/"
    echo -e ""
}

# Prints the Team ID from a signing file of an earlier build with these scripts
function fastlane_saved_team_id() {
    cat ~/Downloads/Build*/*ConfigOverride.xcconfig 2>/dev/null \
        | grep -E "^[[:space:]]*(LOOP_DEVELOPMENT_TEAM|LF_DEVELOPMENT_TEAM|DEVELOPER_TEAM)[[:space:]]*=" \
        | sed -E 's/^[^=]*=[[:space:]]*//; s/[[:space:]]*$//' \
        | grep -E "^[A-Z0-9]{10}$" | head -1
}

function fastlane_ask_teamid() {
    local default="$TEAMID"
    # Secrets entered next to saved ones are another person's
    if [ -z "$default" ] && [ "$FASTLANE_SAVED_SECRETS_FOUND" != "1" ]; then
        default=$(fastlane_saved_team_id)
    fi
    while true; do
        fastlane_prompt "TEAMID (your Apple Developer Team ID)" "$default"
        if [[ "$FASTLANE_INPUT" =~ ^[A-Z0-9]{10}$ ]]; then
            TEAMID="$FASTLANE_INPUT"
            fastlane_input_ok "TEAMID has the right format"
            return
        fi
        fastlane_input_error "TEAMID must be 10 characters, only capital letters and numbers" \
            "Find it on https://developer.apple.com/account under Membership Details"
        default=""
    done
}

function fastlane_ask_issuer_id() {
    local uuid_format='^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$'
    while true; do
        fastlane_prompt "FASTLANE_ISSUER_ID (Issuer ID of the API key)" "$FASTLANE_ISSUER_ID"
        if [[ "$FASTLANE_INPUT" =~ $uuid_format ]]; then
            FASTLANE_ISSUER_ID="$FASTLANE_INPUT"
            fastlane_input_ok "FASTLANE_ISSUER_ID has the right format"
            return
        fi
        fastlane_input_error "FASTLANE_ISSUER_ID must look like 12345678-abcd-1234-abcd-123456789012" \
            "Copy it from the Keys tab at ${URL_ASC_API_KEYS}"
        FASTLANE_ISSUER_ID=""
    done
}

function fastlane_key_is_valid() {
    printf '%s\n' "$1" | openssl pkcs8 -nocrypt -topk8 >/dev/null 2>&1
}

# Sets FASTLANE_INPUT to one answer to the key prompt, without showing it
#   The lines of a paste arrive together, so the lines that follow within a second
#   belong to the same answer, and a key is read on to its END line
function fastlane_read_key_answer() {
    local line
    read -r -s -p "  FASTLANE_KEY: " line || fastlane_end_of_input "$line"
    FASTLANE_INPUT="$line"
    while IFS= read -r -s -t 1 line; do
        FASTLANE_INPUT="${FASTLANE_INPUT}"$'\n'"${line}"
    done
    if [[ "$FASTLANE_INPUT" == *"-----BEGIN"* ]]; then
        while [[ "$FASTLANE_INPUT" != *"-----END"* ]]; do
            if ! IFS= read -r -s line && [ -z "$line" ]; then
                break
            fi
            FASTLANE_INPUT="${FASTLANE_INPUT}"$'\n'"${line}"
        done
    fi
    echo -e ""
}

# Prints the key in $1 in PEM form; the text may be on one line or many,
#   with or without the BEGIN and END lines
function fastlane_normalize_key() {
    local body=$(printf '%s' "$1" | tr -d ' \t\r\n')
    body="${body#*-----BEGINPRIVATEKEY-----}"
    body="${body%%-----ENDPRIVATEKEY-----*}"
    printf '%s\n' "-----BEGIN PRIVATE KEY-----"
    printf '%s' "$body" | fold -w 64
    printf '\n%s\n' "-----END PRIVATE KEY-----"
}

function fastlane_ask_key() {
    local answer path name
    # A second download of the same file is named AuthKey_XXXXXXXXXX (1).p8
    local key_file_name='^AuthKey_([A-Z0-9]{10})( \([0-9]+\))?\.p8$'
    echo -e "  FASTLANE_KEY is the API key file (AuthKey_XXXXXXXXXX.p8) you downloaded"
    echo -e "    Drag the file into this window and hit return,"
    echo -e "    or paste the whole text of the file, from -----BEGIN to -----END PRIVATE KEY-----,"
    echo -e "    and hit return"
    echo -e "    What you drag or paste is hidden"
    if [ -n "$FASTLANE_KEY" ]; then
        echo -e "    Hit return to keep the key you entered before"
    fi
    while true; do
        fastlane_read_key_answer
        answer=$(fastlane_trim "$FASTLANE_INPUT")
        FASTLANE_INPUT=""
        FASTLANE_KEY_FILE_ID=""
        if [ -z "$answer" ] && [ -n "$FASTLANE_KEY" ]; then
            fastlane_input_ok "Keeping the key you entered before"
            return
        elif [ -z "$answer" ]; then
            continue
        elif [[ "$answer" == *"-----BEGIN"* ]] || [[ "$answer" == *$'\n'* ]]; then
            answer=$(fastlane_normalize_key "$answer")
        else
            # A dragged file arrives as a path in quotes, or with a backslash
            #   before each space, parenthesis and other special character
            if [[ "$answer" == \'*\' ]] || [[ "$answer" == \"*\" ]]; then
                path="${answer:1:${#answer}-2}"
            else
                path=$(printf '%s' "$answer" | sed 's/\\\(.\)/\1/g')
            fi
            path="${path/#\~/$HOME}"
            if [[ "$path" != /* ]]; then
                fastlane_input_error "That is neither a key file nor the text of a key" \
                    "Drag the AuthKey_XXXXXXXXXX.p8 file into this window and hit return"
                continue
            fi
            if [ ! -f "$path" ]; then
                fastlane_input_error "No file found at: ${path}"
                continue
            fi
            answer=$(cat "$path")
            name=$(basename "$path")
            echo -e "  Read ${name}"
            if [[ "$name" =~ $key_file_name ]]; then
                FASTLANE_KEY_FILE_ID="${BASH_REMATCH[1]}"
            fi
        fi
        if fastlane_key_is_valid "$answer"; then
            FASTLANE_KEY="$answer"
            fastlane_input_ok "FASTLANE_KEY is a valid private key"
            fastlane_check_key_file_id
            return
        fi
        fastlane_input_error "That is not a valid API key" \
            "Use the .p8 file from the Keys tab at ${URL_ASC_API_KEYS}" \
            "Apple lets you download it only once; if it is lost, create a new key"
    done
}

# The file name of a downloaded key holds its Key ID
function fastlane_check_key_file_id() {
    if [ -z "$FASTLANE_KEY_FILE_ID" ] || [ "$FASTLANE_KEY_FILE_ID" = "$FASTLANE_KEY_ID" ]; then
        return
    fi
    fastlane_input_error "The key file is for Key ID ${FASTLANE_KEY_FILE_ID}" \
        "and FASTLANE_KEY_ID is ${FASTLANE_KEY_ID}"
    FASTLANE_KEY_ID="$FASTLANE_KEY_FILE_ID"
    fastlane_ask_key_id
}

function fastlane_ask_key_id() {
    local default="$FASTLANE_KEY_ID"
    while true; do
        fastlane_prompt "FASTLANE_KEY_ID (Key ID of the API key)" "$default"
        if [[ "$FASTLANE_INPUT" =~ ^[A-Z0-9]{10}$ ]]; then
            FASTLANE_KEY_ID="$FASTLANE_INPUT"
            fastlane_input_ok "FASTLANE_KEY_ID has the right format"
            return
        fi
        fastlane_input_error "FASTLANE_KEY_ID must be 10 characters, only capital letters and numbers" \
            "Copy it from the Keys tab at ${URL_ASC_API_KEYS}"
        default=""
    done
}

# Checks the API key with App Store Connect, and the Team ID against the account
# Returns 1 when the key is rejected, 2 when the Team ID does not match
function fastlane_check_api_key() {
    local response="${FASTLANE_TMP}/asc.json"
    local status teams

    echo -e "  Checking the API key with App Store Connect..."
    status=$(fastlane_asc_get "/v1/bundleIds?limit=200&fields%5BbundleIds%5D=seedId" "$response")
    case "$status" in
        200)
            teams=$(fastlane_json "$response" 'd["data"].map { |b| b["attributes"]["seedId"] }.uniq')
            if [ -n "$teams" ] && [[ " $teams " != *" $TEAMID "* ]]; then
                fastlane_input_error "No identifier in the account of the API key starts with TEAMID ${TEAMID}" \
                    "The identifiers in that account start with: ${teams}" \
                    "This usually means TEAMID is from another account" \
                    "Some older accounts use a different prefix, then TEAMID can still be right"
                FASTLANE_CHOICE=""
                options=("Enter TEAMID again" "Keep TEAMID ${TEAMID}" "$(exit_or_return_menu)")
                actions=("FASTLANE_CHOICE=again" "FASTLANE_CHOICE=keep" "exit_script")
                menu_select "${options[@]}" "${actions[@]}"
                echo -e ""
                if [ "$FASTLANE_CHOICE" = "again" ]; then
                    return 2
                fi
            fi
            fastlane_input_ok "App Store Connect accepted the API key"
            return 0
            ;;
        401)
            fastlane_input_error "App Store Connect did not accept the API key" \
                "Check that FASTLANE_ISSUER_ID, FASTLANE_KEY_ID and FASTLANE_KEY belong together" \
                "and that the key is not revoked: ${URL_ASC_API_KEYS}"
            ;;
        403)
            fastlane_input_error "App Store Connect refused the request" \
                "$(fastlane_asc_error_detail "$response")" \
                "The key needs the Admin role, and all agreements must be accepted:" \
                "https://appstoreconnect.apple.com/business"
            ;;
        *)
            fastlane_input_error "Could not reach App Store Connect (status ${status})" \
                "Check the internet connection"
            ;;
    esac
    return 1
}

# In the order of the documentation
function fastlane_ask_key_fields() {
    fastlane_ask_key_id
    fastlane_ask_issuer_id
    fastlane_ask_key
}

function fastlane_ask_api_key() {
    local result
    fastlane_ask_key_fields
    while true; do
        fastlane_check_api_key
        result=$?
        if [ $result -eq 0 ]; then
            return
        elif [ $result -eq 2 ]; then
            fastlane_ask_teamid
        else
            fastlane_retry_or_exit "Enter the API key again"
            fastlane_ask_key_fields
        fi
    done
}

function fastlane_retry_or_exit() {
    options=("$1" "$(exit_or_return_menu)")
    actions=("do_continue" "exit_script")
    menu_select "${options[@]}" "${actions[@]}"
    echo -e ""
}

# Returns 0 when the token works, and sets GITHUB_LOGIN
function fastlane_check_gh_pat() {
    local response="${FASTLANE_TMP}/github_user.json"
    local status scopes
    local repo_scope='(^|[ ,])repo($|,)'

    echo -e "  Checking the token with GitHub..."
    status=$(fastlane_github_api GET /user "$response")
    case "$status" in
        200)
            GITHUB_LOGIN=$(fastlane_json "$response" 'd["login"]')
            scopes=$(grep -i '^x-oauth-scopes:' "${response}.headers" | cut -d ' ' -f2- | tr -d '\r')
            if [[ "$GH_PAT" == ghp_* ]] && [[ ! "$scopes" =~ $repo_scope ]]; then
                fastlane_input_error "The token works, but it does not have the repo scope" \
                    "fastlane needs repo to use your Match-Secrets repository" \
                    "Edit the token at ${URL_GITHUB_TOKENS} and select repo and workflow"
                return 1
            fi
            fastlane_input_ok "GitHub accepted the token for ${GITHUB_LOGIN}"
            return 0
            ;;
        401)
            fastlane_input_error "GitHub did not accept the token" \
                "Check that it is copied correctly and has not expired:" \
                "${URL_GITHUB_TOKENS}"
            ;;
        *)
            fastlane_input_error "Could not reach GitHub (status ${status})" \
                "Check the internet connection"
            ;;
    esac
    return 1
}

function fastlane_ask_gh_pat() {
    local token_format='^(ghp_[a-zA-Z0-9]{36}|github_pat_[a-zA-Z0-9_]{82})$'
    while true; do
        fastlane_prompt_hidden "GH_PAT (GitHub personal access token, hidden while you type or paste)"
        if [ -z "$FASTLANE_INPUT" ]; then
            continue
        fi
        if [[ ! "$FASTLANE_INPUT" =~ $token_format ]]; then
            echo -e "  ${INFO_FONT}That does not look like a GitHub token (${#FASTLANE_INPUT} characters)${NC}"
            echo -e "     A token usually starts with ghp_ or github_pat_; asking GitHub anyway"
        fi
        GH_PAT="$FASTLANE_INPUT"
        if fastlane_check_gh_pat; then
            return
        fi
        fastlane_retry_or_exit "Enter GH_PAT again"
    done
}

# Returns 0 when Match-Secrets exists, is private and the token can write to it
#   1 when it is missing, 2 for any other problem. Sets MATCH_SECRETS_EMPTY
function fastlane_check_match_secrets() {
    local response="${FASTLANE_TMP}/match_secrets.json"
    local status

    status=$(fastlane_github_api GET "/repos/${MATCH_OWNER}/Match-Secrets" "$response")
    if [ "$status" = "404" ]; then
        return 1
    elif [ "$status" != "200" ]; then
        fastlane_input_error "Could not look up ${MATCH_OWNER}/Match-Secrets on GitHub (status ${status})"
        return 2
    fi
    if [ "$(fastlane_json "$response" 'd["private"]')" != "true" ]; then
        fastlane_input_error "github.com/${MATCH_OWNER}/Match-Secrets is public" \
            "It holds your signing certificates and must be private" \
            "Change it to private in the repository settings, then run this script again"
        exit_message
    fi
    if [ "$(fastlane_json "$response" 'd["permissions"]["push"]')" != "true" ]; then
        fastlane_input_error "The token cannot write to ${MATCH_OWNER}/Match-Secrets" \
            "Give the token access to that repository at ${URL_GITHUB_TOKENS}"
        return 2
    fi
    status=$(fastlane_github_api GET "/repos/${MATCH_OWNER}/Match-Secrets/commits?per_page=1" "$response")
    if [ "$status" = "409" ]; then
        MATCH_SECRETS_EMPTY=1
    else
        MATCH_SECRETS_EMPTY=0
    fi
    fastlane_input_ok "Found the private repository ${MATCH_OWNER}/Match-Secrets"
    return 0
}

function fastlane_create_match_secrets() {
    local response="${FASTLANE_TMP}/create_match_secrets.json"
    local path="/user/repos"
    local status
    if [ "$MATCH_OWNER" != "$GITHUB_LOGIN" ]; then
        path="/orgs/${MATCH_OWNER}/repos"
    fi
    status=$(fastlane_github_api POST "$path" "$response" '{"name":"Match-Secrets","private":true}')
    if [ "$status" != "201" ]; then
        fastlane_input_error "Could not create ${MATCH_OWNER}/Match-Secrets (status ${status})" \
            "$(fastlane_json "$response" 'd["message"]')" \
            "Create a private repository named Match-Secrets on github.com, then try again"
    fi
}

function fastlane_enter_match_owner() {
    fastlane_prompt "GitHub account or organization that has Match-Secrets" ""
    if [ -n "$FASTLANE_INPUT" ]; then
        MATCH_OWNER="$FASTLANE_INPUT"
    fi
}

# Prints the organizations, one per line, where the token can see a Match-Secrets repository
function fastlane_match_secrets_orgs() {
    local response="${FASTLANE_TMP}/org_repos.json"
    local page=1
    local status
    while [ $page -le 10 ]; do
        status=$(fastlane_github_api GET "/user/repos?affiliation=organization_member&per_page=100&page=${page}" "$response")
        [ "$status" = "200" ] || return
        ruby -rjson -e 'JSON.parse(File.read(ARGV[0])).each { |r| puts r["owner"]["login"] if r["name"].casecmp?("Match-Secrets") }' \
            "$response" 2>/dev/null | grep -E '^[A-Za-z0-9-]+$'
        [ "$(fastlane_json "$response" 'd.length')" = "100" ] || return
        page=$((page + 1))
    done
}

# Sets MATCH_OWNER to an organization that has Match-Secrets; the user picks when there are several
function fastlane_find_match_owner_in_orgs() {
    local orgs=()
    local org
    while read -r org; do
        [ -n "$org" ] && orgs+=("$org")
    done < <(fastlane_match_secrets_orgs | sort -u)

    if [ ${#orgs[@]} -eq 0 ]; then
        return 1
    fi
    echo -e "  ${INFO_FONT}Match-Secrets was found in your GitHub organizations${NC}"
    echo -e "    Use it only if it holds your own certificates,"
    echo -e "    for example the organization that has your fork"
    echo -e ""
    options=()
    actions=()
    for org in "${orgs[@]}"; do
        options+=("Use ${org}/Match-Secrets")
        actions+=("MATCH_OWNER=${org}")
    done
    options+=("Use Match-Secrets in another GitHub account or organization" "$(exit_or_return_menu)")
    actions+=("fastlane_enter_match_owner" "exit_script")
    menu_select "${options[@]}" "${actions[@]}"
    echo -e ""
    return 0
}

function fastlane_ask_match_owner() {
    local result
    local searched_orgs=0
    MATCH_OWNER="${MATCH_OWNER:-$GITHUB_LOGIN}"
    echo -e "  Looking for the Match-Secrets repository..."
    while true; do
        fastlane_check_match_secrets
        result=$?
        if [ $result -eq 0 ]; then
            return
        fi
        if [ $result -eq 1 ] && [ $searched_orgs -eq 0 ]; then
            searched_orgs=1
            echo -e "  No Match-Secrets in github.com/${MATCH_OWNER}, looking in your organizations..."
            if fastlane_find_match_owner_in_orgs; then
                continue
            fi
        fi
        if [ $result -eq 1 ]; then
            echo -e "  ${INFO_FONT}There is no Match-Secrets repository in github.com/${MATCH_OWNER}${NC}"
            echo -e "    fastlane keeps your signing certificates there, encrypted with MATCH_PASSWORD"
            echo -e "    If you build in a browser, it is in the account or organization that has your fork"
            echo -e ""
            options=("Create a private Match-Secrets for ${MATCH_OWNER}" \
                "Use Match-Secrets in another GitHub account or organization" \
                "$(exit_or_return_menu)")
            actions=("fastlane_create_match_secrets" "fastlane_enter_match_owner" "exit_script")
        else
            options=("Check again" \
                "Use Match-Secrets in another GitHub account or organization" \
                "$(exit_or_return_menu)")
            actions=("do_continue" "fastlane_enter_match_owner" "exit_script")
        fi
        menu_select "${options[@]}" "${actions[@]}"
        echo -e ""
    done
}

# Replaces the secrets in fastlane output with ********, so the logs can be shared
function fastlane_hide_secrets() {
    GH_PAT="$GH_PAT" \
    MATCH_PASSWORD="$MATCH_PASSWORD" \
    FASTLANE_KEY="$FASTLANE_KEY" \
    MATCH_OWNER="$MATCH_OWNER" \
    KEYCHAIN_PASSWORD="$FASTLANE_BUILD_KEYCHAIN_PASSWORD" \
        ruby -e '
            $stdout.sync = true
            pat = ENV["GH_PAT"].to_s
            secrets = [pat, ENV["MATCH_PASSWORD"].to_s, ["#{ENV["MATCH_OWNER"]}:#{pat}"].pack("m0"), ENV["KEYCHAIN_PASSWORD"].to_s]
            secrets += ENV["FASTLANE_KEY"].to_s.lines.map(&:strip).reject { |l| l.start_with?("-----") }
            secrets = secrets.reject { |s| s.length < 4 }.uniq.sort_by { |s| -s.length }
            $stdin.each_line do |line|
                line = line.scrub
                secrets.each { |s| line = line.gsub(s, "********") }
                print line.gsub(/(authorization:\s*(basic|bearer|token)\s+)[^\s\x27"]+/i, "\\1********")
            end'
}

# Runs a lane with the secrets in its environment, shows each fastlane step
#   and saves the full output to the log file. Returns the exit status of fastlane
#   TZ is UTC, as on the GitHub runners; Loop reads its build date only in UTC
function fastlane_run_lane() {
    local lane="$1"
    local log="$2"
    local line
    TEAMID="$TEAMID" \
    FASTLANE_ISSUER_ID="$FASTLANE_ISSUER_ID" \
    FASTLANE_KEY_ID="$FASTLANE_KEY_ID" \
    FASTLANE_KEY="$FASTLANE_KEY" \
    GH_PAT="$GH_PAT" \
    MATCH_PASSWORD="$MATCH_PASSWORD" \
    MATCH_KEYCHAIN_NAME="$FASTLANE_BUILD_KEYCHAIN" \
    MATCH_KEYCHAIN_PASSWORD="$FASTLANE_BUILD_KEYCHAIN_PASSWORD" \
    GITHUB_REPOSITORY_OWNER="$MATCH_OWNER" \
    GITHUB_WORKSPACE="$(pwd)" \
    FASTLANE_SKIP_UPDATE_CHECK=1 \
    FASTLANE_HIDE_CHANGELOG=1 \
    FASTLANE_DISABLE_COLORS=1 \
    LC_ALL=en_US.UTF-8 \
    LANG=en_US.UTF-8 \
    TZ=UTC \
        bundle exec fastlane "$lane" < /dev/null 2>&1 | fastlane_hide_secrets | tee "$log" | while IFS= read -r line; do
            case "$line" in
                *"--- Step: "*)
                    line="${line##*--- Step: }"
                    echo -e "    ${line% ---}"
                    ;;
            esac
        done
    return ${PIPESTATUS[0]}
}

function fastlane_show_errors() {
    local log="$1"
    echo -e ""
    grep -E "\[!\]|error:|ERROR|Error:" "$log" | grep -v "^\s*$" | sort -u | head -20
    echo -e ""
    if grep -q -e "required agreement" -e "license agreement" "$log"; then
        echo -e "  ${INFO_FONT}Apple needs you to accept an updated agreement${NC}"
        echo -e "    Accept it at https://developer.apple.com/account"
        echo -e "    and at https://appstoreconnect.apple.com/business"
        echo -e "    then wait a few minutes and run this script again"
        echo -e ""
    fi
    echo -e "  The full log is saved to:"
    echo -e "    ${log}"
}

# Returns 0 when MATCH_PASSWORD decrypts a certificate in Match-Secrets, 1 when it does not,
#   2 when there is no certificate to check it with or GitHub cannot be reached
function fastlane_check_match_password() {
    local tree="${FASTLANE_TMP}/match_tree.json"
    local file="${FASTLANE_TMP}/match_cert.json"
    local branch path status
    # match keeps the certificates in the master branch
    for branch in master main; do
        status=$(fastlane_github_api GET "/repos/${MATCH_OWNER}/Match-Secrets/git/trees/${branch}?recursive=1" "$tree")
        [ "$status" = "200" ] && break
    done
    [ "$status" = "200" ] || return 2
    path=$(fastlane_json "$tree" "d['tree'].map { |f| f['path'] }.find { |p| p.start_with?('certs/') && p.end_with?('.cer') }")
    [ -n "$path" ] || return 2
    status=$(fastlane_github_api GET "/repos/${MATCH_OWNER}/Match-Secrets/contents/${path}?ref=${branch}" "$file")
    [ "$status" = "200" ] || return 2

    # The same decryption as fastlane match (match/lib/match/encryption/encryption.rb)
    MATCH_PASSWORD="$MATCH_PASSWORD" ruby -rjson -ropenssl -e '
        def certificate(der)
            OpenSSL::X509::Certificate.new(der.to_s) rescue nil
        end
        begin
            stored = JSON.parse(File.read(ARGV[0]))["content"].unpack1("m").unpack1("m")
            password = ENV["MATCH_PASSWORD"]
            if stored.start_with?("match_encrypted_v2__")
                salt, tag, data = stored[20..27], stored[28..43], stored[44..-1]
                k = OpenSSL::KDF.pbkdf2_hmac(password, salt: salt, iterations: 10_000, length: 68, hash: "sha256")
                cipher = OpenSSL::Cipher.new("aes-256-gcm").decrypt
                cipher.key = k[0..31]
                cipher.iv = k[32..43]
                cipher.auth_data = k[44..-1]
                cipher.auth_tag = tag
                der = cipher.update(data) + cipher.final
            else
                salt, data = stored[8..15], stored[16..-1]
                der = ["MD5", "SHA256"].map { |hash|
                    begin
                        cipher = OpenSSL::Cipher.new("aes-256-cbc").decrypt
                        cipher.pkcs5_keyivgen(password, salt, 1, hash)
                        cipher.update(data) + cipher.final
                    rescue
                        nil
                    end
                }.find { |d| certificate(d) }
            end
            exit(certificate(der) ? 0 : 1)
        rescue StandardError
            exit 1
        end' "$file"
}

function fastlane_report_unchecked_match_password() {
    echo -e "  ${INFO_FONT}MATCH_PASSWORD could not be checked now${NC}"
    echo -e "    Match-Secrets has no certificate yet, or GitHub could not be reached"
    echo -e "    fastlane uses it when it gets the certificate"
}

function fastlane_ask_match_password() {
    local result
    while true; do
        fastlane_prompt_hidden "MATCH_PASSWORD (hidden while you type or paste)"
        [ -z "$FASTLANE_INPUT" ] && continue
        MATCH_PASSWORD="$FASTLANE_INPUT"

        if [ "$MATCH_SECRETS_EMPTY" = "1" ]; then
            echo -e "  Match-Secrets is empty, so this becomes the password for your certificates"
            echo -e "  Keep it somewhere safe; every build with these secrets needs it"
            fastlane_prompt_hidden "Type MATCH_PASSWORD again"
            if [ "$FASTLANE_INPUT" != "$MATCH_PASSWORD" ]; then
                fastlane_input_error "The two passwords are not the same"
                continue
            fi
            fastlane_input_ok "MATCH_PASSWORD is set"
            return
        fi

        fastlane_check_match_password
        result=$?
        if [ $result -eq 0 ]; then
            fastlane_input_ok "MATCH_PASSWORD opens Match-Secrets"
            return
        elif [ $result -eq 2 ]; then
            fastlane_report_unchecked_match_password
            return
        fi
        fastlane_input_error "MATCH_PASSWORD cannot open ${MATCH_OWNER}/Match-Secrets" \
            "Use the password you chose the first time you built with these secrets"
        options=("Enter MATCH_PASSWORD again" \
            "Use Match-Secrets in another GitHub account or organization" \
            "$(exit_or_return_menu)")
        actions=("do_continue" "fastlane_change_match_owner" "exit_script")
        menu_select "${options[@]}" "${actions[@]}"
        echo -e ""
    done
}

function fastlane_change_match_owner() {
    fastlane_enter_match_owner
    fastlane_ask_match_owner
}

############################################################
# Saved secrets
############################################################

function fastlane_keychain_read() {
    security find-generic-password -s "$FASTLANE_KEYCHAIN_SERVICE" -a "$1" -w 2>/dev/null
}

# Loads the saved secrets only when all of them are saved
function fastlane_load_saved_secrets() {
    local name value
    for name in $FASTLANE_SECRET_NAMES; do
        value=$(fastlane_keychain_read "$name") || return 1
        [ -z "$value" ] && return 1
    done
    for name in $FASTLANE_SECRET_NAMES; do
        value=$(fastlane_keychain_read "$name" | base64 -D)
        eval "$name=\"\$value\""
    done
    return 0
}

# The keychain holds each value as base64, because security prints values
#   that are not plain ASCII, such as a multi-line key or ö in a password, as hex
function fastlane_saved_value() {
    printf '%s' "${!1}" | base64 | tr -d '\n'
}

# The values go to security on stdin, so they never appear in the process list
function fastlane_save_secrets() {
    local name
    for name in $FASTLANE_SECRET_NAMES; do
        printf 'add-generic-password -U -s %s -a %s -X %s\n' "$FASTLANE_KEYCHAIN_SERVICE" "$name" \
            "$(fastlane_saved_value "$name" | xxd -p | tr -d '\n')"
    done | security -i >/dev/null 2>&1
    for name in $FASTLANE_SECRET_NAMES; do
        if [ "$(fastlane_keychain_read "$name")" != "$(fastlane_saved_value "$name")" ]; then
            fastlane_input_error "Could not save ${name} in the keychain"
            return
        fi
    done
    echo -e "✅ ${SUCCESS_FONT}The secrets are saved in your login keychain${NC}"
    echo -e "  To remove them, open Keychain Access and search for ${FASTLANE_KEYCHAIN_SERVICE}"
}

function fastlane_offer_to_save() {
    section_divider
    echo -e "${INFO_FONT}Save the secrets for next time?${NC}"
    echo -e "  Until this script ends, you can build more apps with them either way"
    echo -e ""
    echo -e "  Saved secrets are kept in the login keychain on this Mac"
    echo -e "    and offered the next time you build Loop, Trio or LoopFollow"
    if [ "$FASTLANE_SAVED_SECRETS_FOUND" = "1" ]; then
        echo -e "    They replace the secrets saved before"
    fi
    echo -e "  When you build for someone else, do not save their secrets"
    echo -e ""
    options=("Save the secrets on this Mac" "Use them only until this script ends")
    actions=("fastlane_save_secrets" "do_continue")
    menu_select "${options[@]}" "${actions[@]}"
}

function fastlane_delete_saved_secrets() {
    local name
    for name in $FASTLANE_SECRET_NAMES; do
        security delete-generic-password -s "$FASTLANE_KEYCHAIN_SERVICE" -a "$name" >/dev/null 2>&1
    done
    FASTLANE_SAVED_SECRETS_FOUND=0
    FASTLANE_SECRETS_SOURCE="new"
    echo -e "✅ ${SUCCESS_FONT}The saved secrets are deleted from this Mac${NC}"
}

function fastlane_use_saved_secrets() {
    FASTLANE_SECRETS_SOURCE="saved"
}

function fastlane_enter_new_secrets() {
    FASTLANE_SECRETS_SOURCE="new"
}

function fastlane_use_gh_pat_only() {
    FASTLANE_SECRETS_SOURCE="github"
}

# Checks secrets that were not typed in now, and asks only for those that are missing or fail
function fastlane_check_known_secrets() {
    local result
    if [ "$FASTLANE_SECRETS_SOURCE" = "saved" ]; then
        section_separator
    fi
    echo -e "${INFO_FONT}Checking the secrets${NC}"
    echo -e ""
    if [[ ! "$TEAMID" =~ ^[A-Z0-9]{10}$ ]]; then
        fastlane_ask_teamid
    fi
    [ -n "$FASTLANE_KEY_ID" ] || fastlane_ask_key_id
    [ -n "$FASTLANE_ISSUER_ID" ] || fastlane_ask_issuer_id
    [ -n "$FASTLANE_KEY" ] || fastlane_ask_key
    while true; do
        fastlane_check_api_key
        result=$?
        if [ $result -eq 0 ]; then
            break
        elif [ $result -eq 2 ]; then
            fastlane_ask_teamid
        else
            fastlane_ask_key_fields
        fi
    done
    if [ "$FASTLANE_SECRETS_SOURCE" = "saved" ] && ! fastlane_check_gh_pat; then
        fastlane_ask_gh_pat
        # Match-Secrets is looked up again for the account of the new token
        MATCH_OWNER=""
    fi
    fastlane_ask_match_owner

    if [ -z "$MATCH_PASSWORD" ]; then
        fastlane_ask_match_password
        return
    fi
    if [ "$MATCH_SECRETS_EMPTY" = "1" ]; then
        fastlane_input_ok "MATCH_PASSWORD is set"
        return
    fi
    fastlane_check_match_password
    case $? in
        0)
            fastlane_input_ok "MATCH_PASSWORD opens Match-Secrets"
            ;;
        1)
            fastlane_input_error "This MATCH_PASSWORD cannot open Match-Secrets"
            fastlane_ask_match_password
            ;;
        *)
            fastlane_report_unchecked_match_password
            ;;
    esac
}

function fastlane_get_secrets() {
    TEAMID=""; FASTLANE_ISSUER_ID=""; FASTLANE_KEY_ID=""; FASTLANE_KEY=""
    GH_PAT=""; MATCH_PASSWORD=""; MATCH_OWNER=""
    FASTLANE_SECRETS_SOURCE="new"
    FASTLANE_SAVED_SECRETS_FOUND=0

    if fastlane_load_saved_secrets; then
        FASTLANE_SAVED_SECRETS_FOUND=1
        section_separator
        echo -e "${INFO_FONT}Saved secrets found${NC}"
        echo -e "  TEAMID:        ${TEAMID}"
        echo -e "  Match-Secrets: github.com/${MATCH_OWNER}/Match-Secrets"
        echo -e ""
        echo -e "  To build for someone else, enter their secrets"
        echo -e "    The saved secrets stay unless you choose to replace them"
        echo -e ""
        options=("Use the saved secrets" "Enter other secrets" "Delete the saved secrets and enter new ones" "$(exit_or_return_menu)")
        actions=("fastlane_use_saved_secrets" "fastlane_enter_new_secrets" "fastlane_delete_saved_secrets" "exit_script")
        menu_select "${options[@]}" "${actions[@]}"
    fi

    if [ "$FASTLANE_SECRETS_SOURCE" = "saved" ]; then
        fastlane_check_known_secrets
        fastlane_save_secrets > /dev/null
        return
    fi

    TEAMID=""; FASTLANE_ISSUER_ID=""; FASTLANE_KEY_ID=""; FASTLANE_KEY=""
    GH_PAT=""; MATCH_PASSWORD=""; MATCH_OWNER=""
    section_separator
    echo -e "${INFO_FONT}Which secrets do you have?${NC}"
    echo -e "  With only GH_PAT, the script can read the other five from your fork on GitHub,"
    echo -e "    when you have built in a browser before"
    echo -e ""
    options=("I have all six secrets" "I have only GH_PAT" "$(exit_or_return_menu)")
    actions=("fastlane_enter_new_secrets" "fastlane_use_gh_pat_only" "exit_script")
    menu_select "${options[@]}" "${actions[@]}"

    if [ "$FASTLANE_SECRETS_SOURCE" = "github" ]; then
        if readout_get_secrets; then
            fastlane_check_known_secrets
            fastlane_offer_to_save
            return
        fi
        echo -e "  Enter the other secrets to continue"
        return_when_ready
    fi

    fastlane_secrets_intro
    fastlane_ask_teamid
    fastlane_ask_api_key
    [ -n "$GH_PAT" ] || fastlane_ask_gh_pat
    MATCH_OWNER=""
    fastlane_ask_match_owner
    fastlane_ask_match_password
    fastlane_offer_to_save
}

############################################################
# Signing file, identifiers and app record
############################################################

# The build signs with TEAMID; a signing file with another Team ID,
#   such as one for another person's apps, is set to TEAMID for this build
#   and changed back when the script ends
function fastlane_use_teamid_in_signing_file() {
    local team_id=$(testflight_team_id)
    if [ -z "$team_id" ] || [ "$team_id" = "$TEAMID" ]; then
        return
    fi
    FASTLANE_SIGNING_BACKUP="${FASTLANE_TMP}/signing_file"
    cp -p "${OVERRIDE_FULLPATH}" "${FASTLANE_SIGNING_BACKUP}"
    sed -i '' "s/^\(${DEV_TEAM_SETTING_NAME}[[:space:]]*=[[:space:]]*\).*/\1${TEAMID}/" "${OVERRIDE_FULLPATH}"
    echo -e ""
    echo -e "${INFO_FONT}This build signs with TEAMID ${TEAMID}${NC}"
    echo -e "  ${OVERRIDE_FULLPATH}"
    echo -e "    has ${DEV_TEAM_SETTING_NAME} = ${team_id}"
    echo -e "    and is changed back when the build is done"
}

function fastlane_restore_signing_file() {
    if [ -n "$FASTLANE_SIGNING_BACKUP" ] && [ -f "$FASTLANE_SIGNING_BACKUP" ]; then
        cp -p "${FASTLANE_SIGNING_BACKUP}" "${OVERRIDE_FULLPATH}"
        FASTLANE_SIGNING_BACKUP=""
    fi
}

function fastlane_add_identifiers() {
    local log="${FASTLANE_LOG_DIR}/identifiers.log"
    echo -e ""
    echo -e "${INFO_FONT}Adding the identifiers for ${FASTLANE_APP_NAME}${NC}"
    if ! fastlane_run_lane identifiers "$log"; then
        echo -e "❌ ${ERROR_FONT}Adding the identifiers failed${NC}"
        fastlane_show_errors "$log"
        exit_message
    fi
    echo -e "✅ ${SUCCESS_FONT}The identifiers are added${NC}"
    fastlane_app_group_instructions
    return_when_ready
}

function fastlane_app_group_instructions() {
    echo -e ""
    echo -e "${INFO_FONT}Next, add the App Group to the identifiers${NC}"
    echo -e "  This is done on the Apple Developer website,"
    echo -e "    once for each new identifier"
    echo -e "  Follow the steps to configure the identifiers here:"
    echo -e "    ${FASTLANE_DOCS_IDENTIFIERS}"
    echo -e ""
}

# Prints how many identifiers the app has: its bundle ID and those of its extensions
function fastlane_count_identifiers() {
    local response="${FASTLANE_TMP}/identifiers.json"
    fastlane_asc_get "/v1/bundleIds?limit=200&filter%5Bidentifier%5D=${FASTLANE_BUNDLE_ID}&fields%5BbundleIds%5D=identifier" "$response" > /dev/null
    fastlane_json "$response" \
        "d['data'].count { |b| i = b['attributes']['identifier']; i == '${FASTLANE_BUNDLE_ID}' || i.start_with?('${FASTLANE_BUNDLE_ID}.') }"
}

# The identifiers lane finds the identifiers that exist and adds those that are missing,
#   such as the identifier of a new extension or of the watch app
function fastlane_check_all_identifiers() {
    local log="${FASTLANE_LOG_DIR}/identifiers.log"
    local before after
    before=$(fastlane_count_identifiers)
    echo -e "  Checking all identifiers of ${FASTLANE_APP_NAME} with fastlane..."
    if ! fastlane_run_lane identifiers "$log" > /dev/null; then
        fastlane_input_error "Checking the identifiers failed"
        fastlane_show_errors "$log"
        exit_message
    fi
    after=$(fastlane_count_identifiers)
    if [ -n "$before" ] && [ -n "$after" ] && [ "$after" -gt "$before" ]; then
        fastlane_input_ok "fastlane added $((after - before)) new identifiers for ${FASTLANE_APP_NAME}"
        echo -e "  This version of ${FASTLANE_APP_NAME} has a part that is new to your account"
        fastlane_app_group_instructions
        return_when_ready
        return
    fi
    fastlane_input_ok "All identifiers of ${FASTLANE_APP_NAME} are in your account"
}

function fastlane_check_app_setup() {
    local response="${FASTLANE_TMP}/app.json"
    local status count

    section_separator
    echo -e "${INFO_FONT}Checking that ${FASTLANE_APP_NAME} is set up in your Apple Developer account${NC}"
    echo -e "  Bundle ID: ${FASTLANE_BUNDLE_ID}"
    echo -e ""

    status=$(fastlane_asc_get "/v1/bundleIds?limit=200&filter%5Bidentifier%5D=${FASTLANE_BUNDLE_ID}&fields%5BbundleIds%5D=identifier" "$response")
    count=$(fastlane_json "$response" "d['data'].count { |b| b['attributes']['identifier'] == '${FASTLANE_BUNDLE_ID}' }")
    if [ "$status" = "200" ] && [ "$count" = "0" ]; then
        echo -e "  The identifiers for ${FASTLANE_APP_NAME} are not in your account yet"
        echo -e "  This is a one-time step for each app"
        echo -e ""
        options=("Add the identifiers" "$(exit_or_return_menu)")
        actions=("fastlane_add_identifiers" "exit_script")
        menu_select "${options[@]}" "${actions[@]}"
    else
        fastlane_check_all_identifiers
    fi

    while true; do
        status=$(fastlane_asc_get "/v1/apps?filter%5BbundleId%5D=${FASTLANE_BUNDLE_ID}&fields%5Bapps%5D=name,bundleId" "$response")
        count=$(fastlane_json "$response" "d['data'].count { |a| a['attributes']['bundleId'] == '${FASTLANE_BUNDLE_ID}' }")
        if [ "$status" = "200" ] && [ "$count" != "0" ]; then
            fastlane_input_ok "The app is in App Store Connect: $(fastlane_json "$response" "d['data'].find { |a| a['attributes']['bundleId'] == '${FASTLANE_BUNDLE_ID}' }['attributes']['name']")"
            return
        fi
        if [ "$status" != "200" ]; then
            fastlane_input_error "Could not look up the app in App Store Connect (status ${status})" \
                "$(fastlane_asc_error_detail "$response")"
            fastlane_retry_or_exit "Check again"
            continue
        fi
        echo -e "  ${INFO_FONT}${FASTLANE_APP_NAME} is not in App Store Connect yet${NC}"
        echo -e "  Create it once on https://appstoreconnect.apple.com/apps"
        echo -e "    Click the + and choose New App"
        echo -e "    Platform: iOS"
        echo -e "    Name: must be unique in the whole App Store, for example ${FASTLANE_APP_NAME}-${TEAMID}"
        echo -e "    Bundle ID: the one that ends in ${FASTLANE_BUNDLE_ID#*${TEAMID}}"
        echo -e "    SKU: anything, for example 123"
        echo -e "    User Access: Full Access"
        echo -e "  Step by step:"
        echo -e "    ${FASTLANE_DOCS_CREATE_APP}"
        echo -e ""
        fastlane_retry_or_exit "Check again"
    done
}

############################################################
# Certificates, build and upload
############################################################

function fastlane_explain_nuke() {
    echo -e "  This revokes every distribution certificate in your Apple Developer team"
    echo -e "    and deletes its App Store profiles, for all your apps, not only ${FASTLANE_APP_NAME},"
    echo -e "    also those built with Xcode or by someone else in the team"
    echo -e "  Apps already installed from TestFlight keep working"
    echo -e "  New builds of those apps use the new certificate"
    echo -e ""
}

function fastlane_nuke_and_create_certs() {
    local log="${FASTLANE_LOG_DIR}/nuke_certs.log"
    echo -e "${INFO_FONT}Revoking the old certificate${NC}"
    if ! fastlane_run_lane nuke_certs "$log"; then
        echo -e "❌ ${ERROR_FONT}Revoking the certificate failed${NC}"
        fastlane_show_errors "$log"
        exit_message
    fi
    log="${FASTLANE_LOG_DIR}/certs.log"
    echo -e "${INFO_FONT}Creating a new certificate${NC}"
    if ! fastlane_run_lane certs "$log"; then
        echo -e "❌ ${ERROR_FONT}Creating the certificate failed${NC}"
        fastlane_show_errors "$log"
        exit_message
    fi
}

function fastlane_certs() {
    local log="${FASTLANE_LOG_DIR}/certs.log"

    section_separator
    echo -e "${INFO_FONT}Getting the certificate and profiles from Match-Secrets${NC}"
    echo -e "  The certificate is kept in a keychain for this build only"
    echo -e ""
    if [ "$FASTLANE_FORCE_NUKE_CERTS" = "true" ]; then
        echo -e "${INFO_FONT}FORCE_NUKE_CERTS is true in your fork, so the certificate is replaced in every build${NC}"
        fastlane_explain_nuke
        fastlane_nuke_and_create_certs
        echo -e "✅ ${SUCCESS_FONT}The certificate and profiles are ready${NC}"
        return
    fi
    if fastlane_run_lane certs "$log"; then
        echo -e "✅ ${SUCCESS_FONT}The certificate and profiles are ready${NC}"
        return
    fi

    echo -e ""
    echo -e "${INFO_FONT}Checking whether the certificate needs to be renewed${NC}"
    rm -f fastlane/new_certificate_needed.txt new_certificate_needed.txt
    fastlane_run_lane check_and_renew_certificates "${FASTLANE_LOG_DIR}/check_certificates.log"
    if [ "$(cat fastlane/new_certificate_needed.txt new_certificate_needed.txt 2>/dev/null)" != "true" ]; then
        echo -e "❌ ${ERROR_FONT}Getting the certificate failed${NC}"
        fastlane_show_errors "$log"
        exit_message
    fi

    section_divider
    echo -e "${INFO_FONT}Your distribution certificate has expired or is missing${NC}"
    if [ "$FASTLANE_ENABLE_NUKE_CERTS" = "true" ]; then
        echo -e "  ENABLE_NUKE_CERTS is true in your fork, so fastlane revokes it and creates a new one"
        fastlane_explain_nuke
        fastlane_nuke_and_create_certs
    else
        echo -e "  fastlane can revoke it and create a new one,"
        echo -e "    as the browser build does when ENABLE_NUKE_CERTS is true in the fork"
        fastlane_explain_nuke
        options=("Create a new certificate" "$(exit_or_return_menu)")
        actions=("fastlane_nuke_and_create_certs" "exit_script")
        menu_select "${options[@]}" "${actions[@]}"
    fi
    echo -e "✅ ${SUCCESS_FONT}The certificate and profiles are ready${NC}"
}

function fastlane_build_and_upload() {
    local log="${FASTLANE_LOG_DIR}/build.log"

    section_separator
    echo -e "${INFO_FONT}Building ${FASTLANE_APP_NAME} with fastlane${NC}"
    echo -e "  This usually takes 10 to 30 minutes"
    echo -e "  The full build log is saved to:"
    echo -e "    ${log}"
    echo -e ""
    if ! fastlane_run_lane "$FASTLANE_BUILD_LANE" "$log"; then
        echo -e "❌ ${ERROR_FONT}The build failed${NC}"
        fastlane_show_errors "$log"
        if grep -q -e "App Group" -e "application-groups" -e "is not set up yet" "$log"; then
            echo -e "  ${INFO_FONT}An identifier of ${FASTLANE_APP_NAME} does not have the App Group${NC}"
            fastlane_app_group_instructions
            echo -e "  Then run this script again; fastlane updates the profiles"
        fi
        exit_message
    fi
    echo -e "✅ ${SUCCESS_FONT}Build succeeded${NC}"
    echo -e ""

    log="${FASTLANE_LOG_DIR}/upload.log"
    echo -e "${INFO_FONT}Uploading ${FASTLANE_APP_NAME} to TestFlight${NC}"
    if ! fastlane_run_lane release "$log"; then
        echo -e "❌ ${ERROR_FONT}The upload failed${NC}"
        fastlane_show_errors "$log"
        exit_message
    fi
    echo -e "✅ ${SUCCESS_FONT}Upload succeeded${NC}"
    echo -e ""
    testflight_next_steps
}

############################################################
# Build keychain
############################################################

# match imports the certificate into a keychain of its own for this build,
#   so codesign uses it without asking, and nothing is left in the login keychain
function fastlane_create_build_keychain() {
    local line
    local keychains=()
    while IFS= read -r line; do
        line=$(fastlane_trim "$line")
        line="${line#\"}"
        line="${line%\"}"
        [ -n "$line" ] && keychains+=("$line")
    done < <(security list-keychains -d user)
    FASTLANE_BUILD_KEYCHAIN="${FASTLANE_TMP}/build.keychain-db"
    FASTLANE_BUILD_KEYCHAIN_PASSWORD=$(openssl rand -hex 24)
    # The password goes to security on stdin, so it never appears in the process list
    printf 'create-keychain -p %s %s\nunlock-keychain -p %s %s\nset-keychain-settings %s\n' \
        "$FASTLANE_BUILD_KEYCHAIN_PASSWORD" "$FASTLANE_BUILD_KEYCHAIN" \
        "$FASTLANE_BUILD_KEYCHAIN_PASSWORD" "$FASTLANE_BUILD_KEYCHAIN" \
        "$FASTLANE_BUILD_KEYCHAIN" | security -i >/dev/null 2>&1
    if [ ! -f "$FASTLANE_BUILD_KEYCHAIN" ]; then
        echo -e "❌ ${ERROR_FONT}Could not create a keychain for the build${NC}"
        FASTLANE_BUILD_KEYCHAIN=""
        exit_message
    fi
    security list-keychains -d user -s "$FASTLANE_BUILD_KEYCHAIN" "${keychains[@]}"
}

# delete-keychain also takes the keychain out of the search list
function fastlane_delete_build_keychain() {
    if [ -z "$FASTLANE_BUILD_KEYCHAIN" ]; then
        return
    fi
    security delete-keychain "$FASTLANE_BUILD_KEYCHAIN" >/dev/null 2>&1
    FASTLANE_BUILD_KEYCHAIN=""
}

function fastlane_cleanup() {
    fastlane_delete_build_keychain
    fastlane_restore_signing_file
    rm -rf "${FASTLANE_TMP}"
}

function fastlane_make_tmp() {
    FASTLANE_TMP=$(mktemp -d)
    trap fastlane_cleanup EXIT
}

############################################################
# Customizations in the workflow of the fork
############################################################

# A browser build customizes the app in the Customize step of the build workflow.
#   A build with the six secrets applies the same customizations, so the app
#   is the same as the one the browser build makes

# Prints the commands of the Customize step, one per line, without comments
function fastlane_workflow_customize_commands() {
    awk '
        function indent(s) { match(s, /^ */); return RLENGTH }
        function flush() { if (buf != "") print buf; buf = "" }
        !in_step && /^ *- name: *Customize/ { in_step = 1; step_indent = indent($0); next }
        in_step && !in_run {
            if ($0 ~ /^ *run: *\|/) { in_run = 1; run_indent = indent($0) }
            else if ($0 !~ /^ *$/ && indent($0) <= step_indent) in_step = 0
            next
        }
        in_run {
            if ($0 ~ /^[ \t]*$/) { flush(); next }
            if (indent($0) <= run_indent) { flush(); exit }
            line = $0
            sub(/^ +/, "", line)
            sub(/[ \t]+$/, "", line)
            if (line ~ /^#/) { flush(); next }
            continued = (line ~ /\\$/)
            if (continued) sub(/[ \t]*\\$/, "", line)
            buf = (buf == "" ? line : buf " " line)
            if (!continued) flush()
        }
        END { flush() }
    ' "$1"
}

# Prints the files in the patches folder, without the placeholder that comes with the app
function fastlane_patch_files() {
    ls ./patches/* 2> /dev/null | grep -v '/save_patches_here\.md$'
}

# Sets FASTLANE_CUSTOM_KINDS and FASTLANE_CUSTOM_ARGS to the customizations of the workflow,
#   in the order of the workflow, and FASTLANE_CUSTOM_UNKNOWN to the commands
#   that are not one of the forms the workflow templates use
function fastlane_read_workflow_customizations() {
    local workflow="$1"
    local command
    local re_patches='^git apply \./patches/\* '
    local re_select='^/bin/bash -c "\$\(curl -fsSL https://raw\.githubusercontent\.com/loopandlearn/lnl-scripts/([A-Za-z0-9_.-]+)/CustomizationSelect\.sh\)"(( +[A-Za-z0-9_]+)+)$'
    local re_url='^curl (https://github\.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+/(commit|pull)/[A-Za-z0-9]+\.patch) \| git apply( --directory=([A-Za-z0-9_.-]+))? -v --whitespace=fix$'
    FASTLANE_CUSTOM_KINDS=()
    FASTLANE_CUSTOM_ARGS=()
    FASTLANE_CUSTOM_UNKNOWN=()
    while IFS= read -r command; do
        if [[ "$command" =~ $re_patches ]]; then
            if [ -n "$(fastlane_patch_files)" ]; then
                FASTLANE_CUSTOM_KINDS+=("folder")
                FASTLANE_CUSTOM_ARGS+=("")
            fi
        elif [[ "$command" =~ $re_select ]]; then
            FASTLANE_CUSTOM_KINDS+=("select")
            FASTLANE_CUSTOM_ARGS+=("${BASH_REMATCH[1]}${BASH_REMATCH[2]}")
        elif [[ "$command" =~ $re_url ]]; then
            FASTLANE_CUSTOM_KINDS+=("url")
            FASTLANE_CUSTOM_ARGS+=("${BASH_REMATCH[1]} ${BASH_REMATCH[4]}")
        elif [[ "$command" != 'if $(ls ./patches/* &> /dev/null); then' ]] && [ "$command" != "fi" ]; then
            FASTLANE_CUSTOM_UNKNOWN+=("$command")
        fi
    done < <(fastlane_workflow_customize_commands "$workflow")
}

function fastlane_show_workflow_customizations() {
    local i name
    for i in "${!FASTLANE_CUSTOM_KINDS[@]}"; do
        set -- ${FASTLANE_CUSTOM_ARGS[$i]}
        case "${FASTLANE_CUSTOM_KINDS[$i]}" in
            folder)
                echo -e "  The patch files in the patches folder of your fork:"
                fastlane_patch_files | sed 's/^/    /'
                ;;
            select)
                shift
                echo -e "  From the Customization Select script:"
                for name in "$@"; do
                    echo -e "    ${name}"
                done
                ;;
            url)
                echo -e "  A patch from GitHub${2:+ for $2}:"
                echo -e "    $1"
                ;;
        esac
    done
}

# Applies one customization the way the workflow does, returns 1 when it fails
function fastlane_apply_workflow_customization() {
    local kind="$1"
    shift
    case "$kind" in
        folder)
            git apply ./patches/* --allow-empty -v --whitespace=fix
            ;;
        select)
            local branch="$1"
            local script
            shift
            script=$(curl -fsSL "https://raw.githubusercontent.com/loopandlearn/lnl-scripts/${branch}/CustomizationSelect.sh") || return 1
            /bin/bash -c "$script" "$@" < /dev/null
            ;;
        url)
            local patch_file="${FASTLANE_TMP}/customization.patch"
            curl -fsSL "$1" -o "$patch_file" || return 1
            git apply ${2:+--directory=$2} -v --whitespace=fix "$patch_file"
            ;;
    esac
}

function fastlane_customize_from_workflow() {
    local workflow=".github/workflows/${FASTLANE_WORKFLOW}"
    local log="${FASTLANE_LOG_DIR}/customizations.log"
    local i command

    [ -n "$FASTLANE_WORKFLOW" ] && [ -f "$workflow" ] || return
    fastlane_read_workflow_customizations "$workflow"
    [ ${#FASTLANE_CUSTOM_KINDS[@]} -eq 0 ] && [ ${#FASTLANE_CUSTOM_UNKNOWN[@]} -eq 0 ] && return

    section_separator
    echo -e "${INFO_FONT}Your fork customizes ${FASTLANE_APP_NAME} in the browser build${NC}"
    echo -e "  The Customize step of ${FASTLANE_WORKFLOW} in your fork has:"
    echo -e ""
    fastlane_show_workflow_customizations
    if [ ${#FASTLANE_CUSTOM_UNKNOWN[@]} -gt 0 ]; then
        echo -e ""
        echo -e "  ${ERROR_FONT}These commands of the Customize step are not applied by this script:${NC}"
        for command in "${FASTLANE_CUSTOM_UNKNOWN[@]}"; do
            echo -e "    ${command}"
        done
    fi
    echo -e ""
    if [ ${#FASTLANE_CUSTOM_KINDS[@]} -eq 0 ]; then
        echo -e "  The app is built without them"
        echo -e ""
        options=("Build without customizations" "$(exit_or_return_menu)")
        actions=("do_continue" "exit_script")
        menu_select "${options[@]}" "${actions[@]}"
        return
    fi

    FASTLANE_CUSTOMIZE=""
    options=("Apply the customizations and build" "Build without customizations" "$(exit_or_return_menu)")
    actions=("FASTLANE_CUSTOMIZE=1" "FASTLANE_CUSTOMIZE=0" "exit_script")
    menu_select "${options[@]}" "${actions[@]}"
    [ "$FASTLANE_CUSTOMIZE" = "1" ] || return

    : > "$log"
    for i in "${!FASTLANE_CUSTOM_KINDS[@]}"; do
        fastlane_apply_workflow_customization "${FASTLANE_CUSTOM_KINDS[$i]}" ${FASTLANE_CUSTOM_ARGS[$i]} 2>&1 | tee -a "$log"
        if [ ${PIPESTATUS[0]} -ne 0 ]; then
            section_divider
            echo -e "❌ ${ERROR_FONT}A customization could not be applied${NC}"
            echo -e "  The customizations after it were not applied either,"
            echo -e "    and the browser build of your fork stops here as well"
            echo -e "  A customization often fails when the fork is behind the app it was forked from,"
            echo -e "    or when the customization is not updated for the latest version yet"
            echo -e "  Run this script again and sync the fork, or build without customizations"
            echo -e ""
            echo -e "  The log is saved to:"
            echo -e "    ${log}"
            exit_message
        fi
    done
    section_divider
    echo -e "✅ ${SUCCESS_FONT}The customizations are applied${NC}"
    echo -e ""
    return_when_ready
}

############################################################
# Repository variables of the fork
############################################################

# The build workflows read these variables from the fork or its organization,
#   and a build with the six secrets follows them in the same way

# Prints the value of a variable in lower case, empty when it is not set
#   A variable in the repository goes before one in the organization
#   Returns 1 when GitHub does not let the token read the variables
function fastlane_repository_variable() {
    local name="$1"
    local response="${FASTLANE_TMP}/variable.json"
    local fork="${FASTLANE_REPO_URL#https://github.com/}"
    local status value
    fork="${fork%.git}"
    status=$(fastlane_github_api GET "/repos/${fork}/actions/variables/${name}" "$response")
    case "$status" in
        200)
            value=$(fastlane_json "$response" 'd["value"]')
            ;;
        404)
            status=$(fastlane_github_api GET "/repos/${fork}/actions/organization-variables?per_page=30" "$response")
            if [ "$status" = "200" ]; then
                value=$(fastlane_json "$response" "d['variables'].find { |v| v['name'] == '${name}' }['value']")
            fi
            ;;
        *)
            return 1
            ;;
    esac
    fastlane_trim "$value" | tr '[:upper:]' '[:lower:]'
}

# Sets FASTLANE_ENABLE_NUKE_CERTS, FASTLANE_FORCE_NUKE_CERTS
#   and FASTLANE_DEV_BRANCH_WARNING_DISABLED
function fastlane_read_repository_variables() {
    FASTLANE_FORCE_NUKE_CERTS=""
    FASTLANE_DEV_BRANCH_WARNING_DISABLED=""
    if ! FASTLANE_ENABLE_NUKE_CERTS=$(fastlane_repository_variable ENABLE_NUKE_CERTS) || \
        ! FASTLANE_FORCE_NUKE_CERTS=$(fastlane_repository_variable FORCE_NUKE_CERTS) || \
        ! FASTLANE_DEV_BRANCH_WARNING_DISABLED=$(fastlane_repository_variable DEV_BRANCH_WARNING_DISABLED); then
        echo -e ""
        echo -e "${INFO_FONT}The repository variables of your fork could not be read${NC}"
        echo -e "  The app is built as if the variables that could not be read are not set"
    fi
}

# Turns off the startup warning of Trio for builds from another branch than main,
#   as the Configure Dev Branch Warning step of the workflow does
function fastlane_configure_dev_branch_warning() {
    [ "$FASTLANE_APP" = "Trio" ] && [ "$FASTLANE_DEV_BRANCH_WARNING_DISABLED" = "true" ] || return
    grep -q "vars.DEV_BRANCH_WARNING_DISABLED" ".github/workflows/${FASTLANE_WORKFLOW}" 2>/dev/null || return
    echo 'SWIFT_ACTIVE_COMPILATION_CONDITIONS = $(inherited) DEV_BRANCH_WARNING_DISABLED' >> ConfigOverride.xcconfig
    echo -e ""
    echo -e "${INFO_FONT}The development branch warning is turned off for this build${NC}"
    echo -e "  DEV_BRANCH_WARNING_DISABLED is true in your fork"
}

# Called by BuildWithSecrets.sh before the user picks the app
function fastlane_prepare_secrets() {
    fastlane_make_tmp
    fastlane_check_prerequisites
    return_when_ready
    fastlane_get_secrets
    export $FASTLANE_SECRET_NAMES
}

# Called by the BuildXXX script from the folder of the downloaded repository,
#   with the secrets exported by BuildWithSecrets.sh
function upload_to_testflight_with_secrets() {
    local name
    for name in $FASTLANE_SECRET_NAMES; do
        if [ -z "${!name}" ]; then
            echo -e "❌ ${ERROR_FONT}${name} is missing${NC}"
            echo -e "  Build with the six secrets from BuildWithSecrets.sh"
            exit_message
        fi
    done

    FASTLANE_APP_NAME="${APP_NAME}"
    FASTLANE_LOG_DIR="${LOCAL_DIR}/TestFlight"
    mkdir -p "${FASTLANE_LOG_DIR}"
    fastlane_make_tmp
    fastlane_read_repository_variables
    fastlane_customize_from_workflow
    fastlane_configure_dev_branch_warning
    export BUNDLE_PATH="${BUILD_DIR}/fastlane_gems"
    fastlane_use_homebrew_ruby

    fastlane_install
    fastlane_create_build_keychain
    if [[ $USE_OVERRIDE_IN_REPO -ge 1 ]]; then
        OVERRIDE_FULLPATH="${LOCAL_DIR}/${REPO_NAME}/${OVERRIDE_FILE}"
    else
        OVERRIDE_FULLPATH="${BUILD_DIR}/${OVERRIDE_FILE}"
    fi
    fastlane_use_teamid_in_signing_file
    FASTLANE_BUNDLE_ID=$(printf "$FASTLANE_BUNDLE_ID_FORMAT" "$TEAMID")
    fastlane_check_app_setup
    fastlane_certs
    fastlane_build_and_upload
}

############################################################
# End of fastlane functions
############################################################
# *** End of inlined file: inline_functions/fastlane_functions.sh ***


# *** Start of inlined file: inline_functions/read_secrets_functions.sh ***
############################################################
# Functions to read the build secrets from the user's fork
#   with only GH_PAT
############################################################

# GitHub never shows a saved secret, but a workflow in the fork can use it
#   A temporary branch with a single workflow encrypts the secrets with a public key
#   made for this one reading, and prints them encrypted in its log
#   The private key is kept only in the memory of this script
#   The workflow run and the branch are deleted afterwards

READOUT_SECRET_NAMES="TEAMID FASTLANE_KEY_ID FASTLANE_ISSUER_ID FASTLANE_KEY MATCH_PASSWORD"
READOUT_BRANCH_PREFIX="lnl-read-secrets-"
READOUT_POLL_SECONDS=3
READOUT_START_SECONDS=60
READOUT_RUN_SECONDS=300

function readout_token_can_add_workflow() {
    local scopes
    [[ "$GH_PAT" == ghp_* ]] || return 0
    scopes=$(grep -i '^x-oauth-scopes:' "${FASTLANE_TMP}/github_user.json.headers" | cut -d ' ' -f2- | tr -d ' \r')
    [[ ",${scopes}," == *",workflow,"* ]]
}

# Prints the forks of Loop, Trio and LoopFollow that the token can write to, one per line
function readout_forks() {
    local response="${FASTLANE_TMP}/readout_repos.json"
    local page=1
    local status
    while [ $page -le 10 ]; do
        status=$(fastlane_github_api GET "/user/repos?affiliation=owner,organization_member&per_page=100&page=${page}" "$response")
        [ "$status" = "200" ] || return
        ruby -rjson -e 'JSON.parse(File.read(ARGV[0])).each { |r|
            puts r["full_name"] if r["fork"] && !r["archived"] && r["name"] =~ /loop|trio/i && r.dig("permissions", "push") }' \
            "$response" 2>/dev/null | grep -E '^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$'
        [ "$(fastlane_json "$response" 'd.length')" = "100" ] || return
        page=$((page + 1))
    done
}

# Prints which of the secrets the workflows in repository $1 can use,
#   its own or those shared by its organization
function readout_names_in() {
    local response="${FASTLANE_TMP}/readout_names.json"
    local found="" kind status name
    status=$(fastlane_github_api GET "/repos/$1/actions/permissions" "$response")
    if [ "$status" = "200" ] && [ "$(fastlane_json "$response" 'd["enabled"]')" = "false" ]; then
        return
    fi
    for kind in secrets organization-secrets; do
        status=$(fastlane_github_api GET "/repos/$1/actions/${kind}?per_page=100" "$response")
        [ "$status" = "200" ] && found="${found} $(fastlane_json "$response" 'd["secrets"].map { |s| s["name"] }')"
    done
    for name in $READOUT_SECRET_NAMES; do
        [[ " ${found} " == *" ${name} "* ]] && printf '%s ' "$name"
    done
}

# Sets READOUT_REPOS and READOUT_NAMES to the fork with the most secrets
#   in each GitHub account or organization
function readout_find_repos() {
    local repo names i
    READOUT_REPOS=()
    READOUT_NAMES=()
    while read -r repo; do
        names=$(readout_names_in "$repo")
        [ -n "$names" ] || continue
        for ((i = 0; i < ${#READOUT_REPOS[@]}; i++)); do
            [ "${READOUT_REPOS[$i]%%/*}" = "${repo%%/*}" ] && break
        done
        if [ $i -eq ${#READOUT_REPOS[@]} ] || \
            [ $(echo $names | wc -w) -gt $(echo ${READOUT_NAMES[$i]} | wc -w) ]; then
            READOUT_REPOS[$i]="$repo"
            READOUT_NAMES[$i]="$names"
        fi
    done < <(readout_forks)
}

# Prints the workflow; $1 is the branch, $2 the names of the secrets and $3 the public key
function readout_workflow() {
    local name
    echo "name: Read build secrets"
    echo "on:"
    echo "  push:"
    echo "    branches: [$1]"
    echo "permissions: {}"
    echo "jobs:"
    echo "  read:"
    echo "    runs-on: ubuntu-latest"
    echo "    timeout-minutes: 3"
    echo "    steps:"
    echo "      - name: Encrypt"
    echo "        env:"
    for name in $2; do
        echo "          ${name}: \${{ secrets.${name} }}"
    done
    echo "        run: |"
    echo "          cat > public.pem <<'KEY'"
    printf '%s\n' "$3" | sed 's/^/          /'
    echo "          KEY"
    echo "          for name in $2; do"
    cat <<'WORKFLOW'
            value="${!name}"
            [ -n "$value" ] || continue
            echo "RESULT_${name}=$(printf '%s' "$value" | openssl pkeyutl -encrypt -pubin -inkey public.pem -pkeyopt rsa_padding_mode:oaep -pkeyopt rsa_oaep_md:sha256 | base64 -w0)"
          done
WORKFLOW
}

# Usage: readout_create path json_data; sets READOUT_SHA, returns 1 when GitHub refuses
function readout_create() {
    local response="${FASTLANE_TMP}/readout_create.json"
    local status
    status=$(fastlane_github_api POST "/repos/${READOUT_REPO}/git/$1" "$response" "$2")
    if [ "$status" != "201" ]; then
        fastlane_input_error "GitHub did not accept the temporary branch (status ${status})" \
            "$(fastlane_json "$response" 'd["message"]')" \
            "The token needs the repo and workflow scopes: ${URL_GITHUB_TOKENS}"
        return 1
    fi
    READOUT_SHA=$(fastlane_json "$response" 'd["sha"]')
}

# Creates the temporary branch, with no files but the workflow
function readout_push() {
    local data
    data=$(readout_workflow "$READOUT_BRANCH" "$1" "$2" | ruby -rjson -e \
        'print JSON.generate(tree: [{ path: ".github/workflows/read_secrets.yml", mode: "100644", type: "blob", content: $stdin.read }])')
    readout_create trees "$data" || return 1
    readout_create commits "{\"message\":\"Read build secrets\",\"tree\":\"${READOUT_SHA}\",\"parents\":[]}" || return 1
    READOUT_PUSHED=1
    readout_create refs "{\"ref\":\"refs/heads/${READOUT_BRANCH}\",\"sha\":\"${READOUT_SHA}\"}"
}

# Waits for the workflow run and saves its log to file $1
function readout_wait_for_log() {
    local response="${FASTLANE_TMP}/readout_run.json"
    local started=$SECONDS
    local id="" state="" status url i
    while [ "$state" != "completed" ]; do
        if [ -z "$id" ] && [ $((SECONDS - started)) -gt $READOUT_START_SECONDS ]; then
            fastlane_input_error "GitHub did not start the workflow" \
                "Check that Actions is turned on: https://github.com/${READOUT_REPO}/actions"
            return 1
        elif [ $((SECONDS - started)) -gt $READOUT_RUN_SECONDS ]; then
            fastlane_input_error "GitHub did not finish the workflow in time" "Try again later"
            return 1
        fi
        sleep $READOUT_POLL_SECONDS
        status=$(fastlane_github_api GET "/repos/${READOUT_REPO}/actions/runs?branch=${READOUT_BRANCH}&per_page=20" "$response")
        [ "$status" = "200" ] || continue
        id=$(fastlane_json "$response" 'd["workflow_runs"][0]["id"]')
        state=$(fastlane_json "$response" 'd["workflow_runs"][0]["status"]')
    done
    if [ "$(fastlane_json "$response" 'd["workflow_runs"][0]["conclusion"]')" != "success" ]; then
        fastlane_input_error "The workflow failed on GitHub"
        return 1
    fi
    fastlane_github_api GET "/repos/${READOUT_REPO}/actions/runs/${id}/jobs" "$response" > /dev/null
    id=$(fastlane_json "$response" 'd["jobs"][0]["id"]')
    # The log can appear a moment after the run has ended
    for i in 1 2 3 4 5; do
        status=$(fastlane_github_api GET "/repos/${READOUT_REPO}/actions/jobs/${id}/logs" "$response")
        if [ "$status" = "302" ]; then
            url=$(grep -i '^location:' "${response}.headers" | cut -d ' ' -f2- | tr -d '\r')
            curl -sf -o "$1" "$url" && return
        fi
        sleep $READOUT_POLL_SECONDS
    done
    fastlane_input_error "GitHub did not give out the log of the workflow"
    return 1
}

# Deletes the workflow run and the temporary branch
function readout_clean_up() {
    local response="${FASTLANE_TMP}/readout_clean.json"
    local runs="/repos/${READOUT_REPO}/actions/runs"
    local clean=1
    local id i status
    [ "$READOUT_PUSHED" = "1" ] || return
    READOUT_PUSHED=0
    echo -e "  Deleting the temporary branch and its workflow run..."
    status=$(fastlane_github_api GET "${runs}?branch=${READOUT_BRANCH}&per_page=20" "$response")
    [ "$status" = "200" ] || clean=0
    for id in $(fastlane_json "$response" 'd["workflow_runs"].map { |r| r["id"] }'); do
        for i in 1 2 3 4 5 6 7 8 9 10; do
            fastlane_github_api GET "${runs}/${id}" "$response" > /dev/null
            [ "$(fastlane_json "$response" 'd["status"]')" = "completed" ] && break
            [ $i -eq 1 ] && fastlane_github_api POST "${runs}/${id}/cancel" "$response" > /dev/null
            sleep $READOUT_POLL_SECONDS
        done
        status=$(fastlane_github_api DELETE "${runs}/${id}" "$response")
        [ "$status" = "204" ] || [ "$status" = "404" ] || clean=0
    done
    status=$(fastlane_github_api DELETE "/repos/${READOUT_REPO}/git/refs/heads/${READOUT_BRANCH}" "$response")
    # 422 is the answer when there is no such branch
    [ "$status" = "204" ] || [ "$status" = "422" ] || clean=0
    if [ $clean -eq 1 ]; then
        fastlane_input_ok "The temporary branch and its workflow run are deleted"
    else
        fastlane_input_error "Not everything could be deleted; the secrets in the log are encrypted" \
            "Delete the workflow run Read build secrets, if it is there:" \
            "  https://github.com/${READOUT_REPO}/actions" \
            "and the branch ${READOUT_BRANCH}, if it is there:" \
            "  https://github.com/${READOUT_REPO}/branches"
    fi
}

# Prints the secret $1 from the log in file $2, decrypted with the private key $3
function readout_decrypt() {
    READOUT_KEY="$3" ruby -ropenssl -e '
        data = File.read(ARGV[1]).scrub[/RESULT_#{ARGV[0]}=([A-Za-z0-9+\/=]+)/, 1] or exit 1
        key = OpenSSL::PKey.read(ENV["READOUT_KEY"])
        print key.decrypt(data.unpack1("m"), "rsa_padding_mode" => "oaep", "rsa_oaep_md" => "sha256")' "$1" "$2" 2>/dev/null
}

# Reads the secrets $2 from the fork $1 into the variables with the same names
#   Returns 1 when none could be read
function readout_read() {
    local log="${FASTLANE_TMP}/readout.log"
    local private_key public_key name value
    local count=0
    READOUT_REPO="$1"
    READOUT_BRANCH="${READOUT_BRANCH_PREFIX}$(openssl rand -hex 6)"
    READOUT_PUSHED=0

    private_key=$(ruby -ropenssl -e 'print OpenSSL::PKey::RSA.new(4096).to_pem')
    public_key=$(READOUT_KEY="$private_key" ruby -ropenssl -e 'print OpenSSL::PKey.read(ENV["READOUT_KEY"]).public_to_pem')
    if [ -z "$public_key" ]; then
        fastlane_input_error "Could not make a key for the reading"
        return 1
    fi

    rm -f "$log"
    trap 'readout_clean_up; fastlane_cleanup' EXIT
    echo -e "  Reading the secrets with GitHub, this takes about a minute..."
    readout_push "$2" "$public_key" && readout_wait_for_log "$log"
    readout_clean_up
    trap fastlane_cleanup EXIT
    [ -f "$log" ] || return 1

    for name in $2; do
        value=$(readout_decrypt "$name" "$log" "$private_key")
        [ -n "$value" ] || continue
        printf -v "$name" '%s' "$value"
        echo -e "  ✅ ${name} is read"
        count=$((count + 1))
    done
    echo -e ""
    [ $count -gt 0 ]
}

# Asks for GH_PAT and reads the other secrets from the fork
#   Returns 1 when the user has to enter them
function readout_get_secrets() {
    local i
    section_separator
    echo -e "${INFO_FONT}Read the secrets with GH_PAT${NC}"
    echo -e ""
    echo -e "  GH_PAT is the token you made for the browser build, with the scopes repo and workflow"
    echo -e "  If it is lost, make a new one at ${URL_GITHUB_TOKENS}"
    echo -e ""
    while true; do
        fastlane_ask_gh_pat
        readout_token_can_add_workflow && break
        fastlane_input_error "The token does not have the workflow scope" \
            "Edit the token at ${URL_GITHUB_TOKENS} and select repo and workflow"
        fastlane_retry_or_exit "Enter GH_PAT again"
    done

    echo -e "  Looking for the secrets in your forks..."
    readout_find_repos
    if [ ${#READOUT_REPOS[@]} -eq 0 ]; then
        fastlane_input_error "None of your forks of Loop, Trio or LoopFollow has the secrets" \
            "or the token cannot see them, or Actions is turned off in the fork"
        return 1
    fi

    echo -e ""
    echo -e "${INFO_FONT}Read the secrets from your fork?${NC}"
    echo -e "  GitHub does not show saved secrets, but a workflow in the fork can use them"
    echo -e "  The script adds a temporary branch to the fork, with a workflow that sends"
    echo -e "    the secrets encrypted to this Mac, and then deletes the branch and the workflow run"
    echo -e "  Your code and your secrets on GitHub are not changed"
    echo -e "  Do this only with your own account, or when the owner has asked you to"
    echo -e ""
    options=()
    actions=()
    for i in "${!READOUT_REPOS[@]}"; do
        options+=("Read from ${READOUT_REPOS[$i]} ($(echo ${READOUT_NAMES[$i]} | wc -w | tr -d ' ') of 5 secrets)")
        actions+=("READOUT_INDEX=$i")
    done
    options+=("Enter the secrets myself" "$(exit_or_return_menu)")
    actions+=("do_continue" "exit_script")
    READOUT_INDEX=""
    menu_select "${options[@]}" "${actions[@]}"
    echo -e ""
    [ -n "$READOUT_INDEX" ] || return 1

    readout_read "${READOUT_REPOS[$READOUT_INDEX]}" "${READOUT_NAMES[$READOUT_INDEX]}" || return 1
    # The browser build uses Match-Secrets in the account that has the fork
    MATCH_OWNER="${READOUT_REPO%%/*}"
    TEAMID=$(fastlane_trim "$TEAMID")
    FASTLANE_KEY_ID=$(fastlane_trim "$FASTLANE_KEY_ID")
    FASTLANE_ISSUER_ID=$(fastlane_trim "$FASTLANE_ISSUER_ID")
    if [ -n "$FASTLANE_KEY" ] && ! fastlane_key_is_valid "$FASTLANE_KEY"; then
        FASTLANE_KEY=$(fastlane_normalize_key "$FASTLANE_KEY")
    fi
    return 0
}

############################################################
# End of functions to read the build secrets
############################################################
# *** End of inlined file: inline_functions/read_secrets_functions.sh ***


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
# *** End of inlined file: src/BuildWithSecrets.sh ***

