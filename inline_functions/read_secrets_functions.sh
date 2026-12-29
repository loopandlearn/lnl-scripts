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
