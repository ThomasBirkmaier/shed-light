#!/bin/bash
# Creates the keys that sign the app and upload it to TestFlight, and stores them
# as secrets of the GitHub environment "testflight".
#
# Run it on a Mac:
#
# scripts/set-up-signing.sh           creates all keys
# scripts/set-up-signing.sh profile   renews only the provisioning profile
#
# Apple wants a new profile after each change of what the app may use, such as a
# folder in iCloud. The certificate and the key for the upload stay as they are.
#
# The script opens each web page that it needs and says what to do there. The keys
# never leave this Mac except into the secrets. The files are deleted at the end,
# also if the script stops early.
set -euo pipefail

readonly BUNDLE_ID="com.thomasbirkmaier.shedlight"
readonly ICLOUD_CONTAINER="iCloud.${BUNDLE_ID}"
readonly CONTAINERS='Entitlements.com\.apple\.developer\.icloud-container-identifiers'
readonly REPOSITORY="ThomasBirkmaier/shed-light"
readonly ENVIRONMENT="testflight"
readonly DOWNLOADS="${HOME}/Downloads"
readonly PORTAL="https://developer.apple.com/account/resources"
readonly KEYS_PAGE="https://appstoreconnect.apple.com/access/integrations/api"
readonly SECRETS_PAGE="https://github.com/${REPOSITORY}/settings/environments"

folder=""
started=""
download=""
request=""
upload_key_id=""
is_key_in_clipboard=no
is_complete=no

# Ends the script with a message.
fail() {
    printf '\nStopped: %s\n' "$1" >&2
    exit 1
}

# Deletes every file and empties the clipboard.
clean_up() {
    if [[ -n "${request}" ]]; then
        rm -f "${request}"
    fi
    if [[ -n "${folder}" ]]; then
        rm -rf "${folder}"
    fi
    if [[ "${is_key_in_clipboard}" == yes ]]; then
        pbcopy < /dev/null
    fi
    if [[ -n "${upload_key_id}" && "${is_complete}" == no ]]; then
        printf '\nThe key %s cannot be downloaded again. Revoke it, then start again:\n%s\n' \
            "${upload_key_id}" "${KEYS_PAGE}" >&2
    fi
}

# Prints the title of a step.
step() {
    printf '\n\033[1m%s\033[0m\n' "$1"
}

# Waits for the Return key.
wait_for_return() {
    printf '%s' "$1"
    read -r _
}

# Waits until a new file of the given name is in the downloads, moves it into the
# working folder, and puts its new path into "download".
wait_for_download() {
    printf 'Waiting for the download of %s ...\n' "$1"
    download=""
    while [[ -z "${download}" ]]; do
        sleep 1
        download="$(find "${DOWNLOADS}" -maxdepth 1 -type f -name "$1" -newer "${started}" -print -quit)"
    done
    printf 'Found %s\n' "${download##*/}"
    mv "${download}" "${folder}/"
    download="${folder}/${download##*/}"
}

# Stores one secret: with the GitHub command line, or by hand through the clipboard.
store_secret() {
    local name="$1" file="$2"
    if [[ "${has_gh}" == yes ]]; then
        gh secret set "${name}" --repo "${REPOSITORY}" --env "${ENVIRONMENT}" < "${file}"
    else
        is_key_in_clipboard=yes
        pbcopy < "${file}"
        printf '\nAdd an environment secret with the name  %s\n' "${name}"
        wait_for_return 'Its value is in the clipboard. Paste it, save, then press Return here. '
        pbcopy < /dev/null
        is_key_in_clipboard=no
    fi
}

# Waits for a provisioning profile, checks that the app can use it, and writes it
# as a secret.
take_profile() {
    local app containers
    wait_for_download '*.mobileprovision'
    /usr/bin/openssl smime -verify -noverify -inform DER -in "${download}" \
        -out "${folder}/profile.plist" 2> /dev/null
    app="$(plutil -extract Entitlements.application-identifier raw "${folder}/profile.plist")"
    [[ "${app#*.}" == "${BUNDLE_ID}" ]] || fail "the profile is for ${app}, not for ${BUNDLE_ID}."
    containers="$(plutil -extract "${CONTAINERS}" json -o - "${folder}/profile.plist" 2> /dev/null || true)"
    [[ "${containers}" == *"\"${ICLOUD_CONTAINER}\""* ]] ||
        fail "the profile does not allow the iCloud container ${ICLOUD_CONTAINER}. docs/testflight.md says how to add it."
    base64 -i "${download}" -o "${folder}/profile.txt"
}

# Opens the page for the secrets if they have to go in by hand.
open_secrets() {
    if [[ "${has_gh}" == no ]]; then
        echo "The GitHub command line is missing or not signed in, so each secret goes in by hand."
        echo "A page opens. Choose the environment \"${ENVIRONMENT}\"."
        open "${SECRETS_PAGE}"
    fi
}

[[ $# -eq 0 || ($# -eq 1 && "$1" == profile) ]] || fail "usage: scripts/set-up-signing.sh [profile]"
[[ "${OSTYPE}" == darwin* ]] || fail "this script needs a Mac."

has_gh=no
if command -v gh > /dev/null && gh auth status --hostname github.com > /dev/null 2>&1; then
    has_gh=yes
    gh api "repos/${REPOSITORY}/environments/${ENVIRONMENT}" --silent ||
        fail "the GitHub command line cannot reach the environment ${ENVIRONMENT}."
fi

trap clean_up EXIT
umask 077
folder="$(mktemp -d)"
started="${folder}/started"
touch "${started}"

if [[ $# -eq 1 ]]; then
    step "1 of 2: Provisioning profile"
    echo "A page opens. Choose ShedLight TestFlight, then Edit. Change nothing, Save, Download."
    open "${PORTAL}/profiles/list"
    take_profile
    step "2 of 2: Secret"
    open_secrets
    store_secret PROVISIONING_PROFILE "${folder}/profile.txt"
    printf '\nDone. The profile is stored, and the file is deleted.\n'
    exit 0
fi

request="${DOWNLOADS}/ShedLight.certSigningRequest"

step "1 of 4: Certificate"
/usr/bin/openssl req -new -newkey rsa:2048 -nodes -sha256 -subj "/CN=ShedLight TestFlight" \
    -keyout "${folder}/key.pem" -out "${request}" 2> /dev/null
echo "A page opens. Choose \"Apple Distribution\", then Continue."
echo "Upload the file ShedLight.certSigningRequest from the downloads, Continue, Download."
open "${PORTAL}/certificates/add"
wait_for_download '*.cer'
certificate="${download}"
/usr/bin/openssl x509 -inform DER -in "${certificate}" -out "${folder}/certificate.pem"
key_of_certificate="$(/usr/bin/openssl x509 -in "${folder}/certificate.pem" -noout -pubkey)"
key_of_request="$(/usr/bin/openssl req -in "${request}" -noout -pubkey)"
[[ "${key_of_certificate}" == "${key_of_request}" ]] ||
    fail "the certificate does not belong to the new key. Start again and upload the new file."

step "2 of 4: Provisioning profile"
echo "A page opens. Choose \"App Store Connect\" under Distribution, then Continue."
echo "App ID: ShedLight (${BUNDLE_ID}). Certificate: the newest one. Name: ShedLight TestFlight."
echo "Generate, Download."
open "${PORTAL}/profiles/add"
take_profile
base64 -i "${certificate}" -o "${folder}/certificate.txt"
certificate_of_profile="$(plutil -extract DeveloperCertificates.0 raw "${folder}/profile.plist")"
[[ "${certificate_of_profile}" == "$(< "${folder}/certificate.txt")" ]] ||
    fail "the profile names another certificate. Start again and choose the newest one."

step "3 of 4: Key for the upload"
echo "A page opens. Under Team Keys press +. Name: ShedLight TestFlight. Access: Developer."
echo "Generate, then Download. Apple offers this download only once."
open "${KEYS_PAGE}"
wait_for_download 'AuthKey_*.p8'
upload_key="${download}"
upload_key_id="$(basename "${upload_key}" .p8)"
upload_key_id="${upload_key_id#AuthKey_}"
upload_key_id="${upload_key_id%% *}"
issuer_id=""
until [[ "${issuer_id}" =~ ^[0-9A-Fa-f-]{36}$ ]]; do
    printf 'Copy the Issuer ID from the top of the same page and paste it here: '
    read -r issuer_id
done

step "4 of 4: Secrets"
open_secrets
printf '%s' "${upload_key_id}" > "${folder}/key-id.txt"
printf '%s' "${issuer_id}" > "${folder}/issuer-id.txt"
store_secret SIGNING_KEY "${folder}/key.pem"
store_secret SIGNING_CERTIFICATE "${folder}/certificate.txt"
store_secret PROVISIONING_PROFILE "${folder}/profile.txt"
store_secret UPLOAD_KEY "${upload_key}"
store_secret UPLOAD_KEY_ID "${folder}/key-id.txt"
store_secret UPLOAD_KEY_ISSUER "${folder}/issuer-id.txt"

is_complete=yes
printf '\nDone. All six secrets are stored, and the files are deleted.\n'
