#!/bin/bash
# Tests set-up-signing.sh and upload-to-testflight.sh on a Mac without an account
# at Apple or GitHub.
#
# Stand-ins play the web pages, the secrets, the export of Xcode and the upload.
# The certificate and the profile come from a certificate authority that lasts
# only for the test.
set -euo pipefail

scripts="$(cd "$(dirname "$0")" && pwd)"
readonly scripts
folder="$(mktemp -d)"
readonly folder
trap 'rm -rf "${folder}"' EXIT
readonly APP="com.thomasbirkmaier.shedlight"
readonly CONTAINER="iCloud.com.thomasbirkmaier.shedlight"
readonly ISSUER="00000000-0000-4000-8000-000000000000"
passed=0
status=0
home=""

# Checks that a command succeeds, and counts it.
check() {
    local description="$1"
    shift
    if ! "$@"; then
        printf 'FAILED: %s\n' "${description}" >&2
        cat "${home}/output.txt" >&2
        exit 1
    fi
    passed=$((passed + 1))
    printf 'ok: %s\n' "${description}"
}

# Succeeds if two files hold the same text, apart from line breaks at the end.
same_text() {
    [[ "$(< "$1")" == "$(< "$2")" ]]
}

# Succeeds if a folder holds no file.
no_file_in() {
    local file
    file="$(find "$1" -type f -print -quit)"
    [[ -z "${file}" ]]
}

# Succeeds if the output of the last run contains a text.
output_has() {
    grep --quiet --fixed-strings -- "$1" "${home}/output.txt"
}

# Writes a stand-in for a command from the standard input.
stand_in() {
    cat > "${home}/bin/$1"
    chmod +x "${home}/bin/$1"
}

# Prepares a home folder and the stand-ins for one case.
prepare() {
    home="${folder}/$1"
    mkdir -p "${home}/Downloads" "${home}/bin" "${home}/secrets" "${home}/made" "${home}/Library/Preferences"
    /usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -subj "/CN=Test authority" -days 1 \
        -keyout "${home}/made/authority.key" -out "${home}/made/authority.pem" 2> /dev/null

    # Plays the web pages: each page puts its file into the downloads.
    stand_in open << 'STAND_IN'
#!/bin/bash
set -euo pipefail
made="${HOME}/made"
case "$1" in
    */certificates/add)
        /usr/bin/openssl x509 -req -in "${HOME}/Downloads/ShedLight.certSigningRequest" \
            -CA "${made}/authority.pem" -CAkey "${made}/authority.key" -set_serial 1 \
            -days 10 -outform DER -out "${made}/distribution.cer" 2> /dev/null
        cp "${made}/distribution.cer" "${HOME}/Downloads/"
        ;;
    */profiles/add | */profiles/list)
        cat > "${made}/profile.plist" << PROFILE
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>DeveloperCertificates</key><array><data>$(base64 -i "${made}/distribution.cer")</data></array>
<key>Entitlements</key><dict>
<key>application-identifier</key><string>TEAM123456.${PROFILE_APP}</string>
<key>com.apple.developer.icloud-container-identifiers</key><array><string>${PROFILE_CONTAINER}</string></array>
</dict>
<key>ExpirationDate</key><date>${PROFILE_END}T00:00:00Z</date>
<key>TeamIdentifier</key><array><string>TEAM123456</string></array>
<key>UUID</key><string>11111111-2222-4333-8444-555555555555</string>
</dict></plist>
PROFILE
        /usr/bin/openssl smime -sign -nodetach -binary -outform DER -in "${made}/profile.plist" \
            -signer "${made}/authority.pem" -inkey "${made}/authority.key" \
            -out "${HOME}/Downloads/ShedLight_TestFlight.mobileprovision"
        ;;
    */access/integrations/api)
        echo "upload key" > "${HOME}/Downloads/AuthKey_TESTKEY123.p8"
        ;;
    *) ;;
esac
STAND_IN

    # Plays the GitHub command line: it is signed in and keeps each secret in a file,
    # apart from the one that it is told to refuse.
    stand_in gh << 'STAND_IN'
#!/bin/bash
set -euo pipefail
if [[ "$1 $2" == "secret set" ]]; then
    # Without "exit", the bash of macOS would go on after a condition that is false.
    [[ "$*" == *"--env testflight"* && "$3" != "${REFUSED_SECRET:-}" ]] || exit 1
    cat > "${HOME}/secrets/$3"
fi
STAND_IN

    # Plays the export of Xcode: it keeps its options and the identities it can see,
    # and it signs an app that may use the given iCloud container.
    stand_in xcodebuild << 'STAND_IN'
#!/bin/bash
set -euo pipefail
while [[ $# -gt 0 ]]; do
    case "$1" in
        -exportOptionsPlist) cp "$2" "${HOME}/made/options.plist" ;;
        -exportPath) export_path="$2" ;;
        *) ;;
    esac
    shift
done
app="${HOME}/made/Payload/ShedLight.app"
rm -rf "${app}"
mkdir -p "${app}" "${export_path}"
cp /usr/bin/true "${app}/ShedLight"
plutil -create xml1 "${app}/Info.plist"
plutil -insert CFBundleExecutable -string ShedLight "${app}/Info.plist"
plutil -insert CFBundleIdentifier -string com.thomasbirkmaier.shedlight "${app}/Info.plist"
right='com\.apple\.developer\.ubiquity-container-identifiers'
plutil -create xml1 "${HOME}/made/rights.plist"
plutil -insert "${right}" -array "${HOME}/made/rights.plist"
plutil -insert "${right}.0" -string "${SIGNED_CONTAINER}" "${HOME}/made/rights.plist"
codesign --force --sign - --entitlements "${HOME}/made/rights.plist" "${app}"
(cd "${HOME}/made" && zip -q -r "${export_path}/ShedLight.ipa" Payload)
find "${HOME}/Library/Developer/Xcode/UserData/Provisioning Profiles" -type f > "${HOME}/made/profiles.txt"
security list-keychains -d user > "${HOME}/made/keychains.txt"
security find-identity > "${HOME}/made/identities.txt"
STAND_IN

    # Plays the upload: it keeps its arguments and the key that it gets. Like the real
    # tool, it ends without an error even if Apple refuses the build.
    stand_in xcrun << 'STAND_IN'
#!/bin/bash
set -euo pipefail
echo "$*" > "${HOME}/made/upload.txt"
while [[ $# -gt 0 ]]; do
    if [[ "$1" == --p8-file-path ]]; then
        cp "$2" "${HOME}/made/uploaded-with.txt"
    fi
    shift
done
echo "ERROR: a message that does not matter"
echo "${UPLOAD_RESULT:-UPLOAD SUCCEEDED with no errors}"
STAND_IN
}

# Runs a script in the prepared home folder and keeps its exit code in "status".
run() {
    status=0
    env HOME="${home}" PATH="${home}/bin:${PATH}" "$@" > "${home}/output.txt" 2>&1 || status=$?
}

# Runs the setup, or the part of it that the last argument names, with a profile
# for the given app and iCloud container that ends on the given day.
run_setup() {
    printf 'not an issuer\n%s\n' "${ISSUER}" > "${home}/made/answers.txt"
    run PROFILE_APP="$1" PROFILE_CONTAINER="$2" PROFILE_END="$3" \
        /bin/bash "${scripts}/set-up-signing.sh" "${@:4}" < "${home}/made/answers.txt"
}

# Runs the upload of an archive with the stored secrets. The export gives the app
# the given iCloud container.
run_upload() {
    local archive="${home}/ShedLight.xcarchive"
    mkdir -p "${archive}"
    plutil -create xml1 "${archive}/Info.plist"
    plutil -insert ApplicationProperties -dictionary "${archive}/Info.plist"
    plutil -insert ApplicationProperties.CFBundleIdentifier -string "${APP}" "${archive}/Info.plist"
    run SIGNED_CONTAINER="$1" SIGNING_KEY="$(< "${home}/secrets/SIGNING_KEY")" \
        SIGNING_CERTIFICATE="$(< "${home}/secrets/SIGNING_CERTIFICATE")" \
        PROVISIONING_PROFILE="$(< "${home}/secrets/PROVISIONING_PROFILE")" \
        UPLOAD_KEY="$(< "${home}/secrets/UPLOAD_KEY")" \
        UPLOAD_KEY_ID="$(< "${home}/secrets/UPLOAD_KEY_ID")" \
        UPLOAD_KEY_ISSUER="$(< "${home}/secrets/UPLOAD_KEY_ISSUER")" \
        /bin/bash "${scripts}/upload-to-testflight.sh" "${archive}"
}

echo "Case: everything is right, and the certificate ends in ten days"
prepare complete
run_setup "${APP}" "${CONTAINER}" 2099-01-01
secrets="${home}/secrets"
made="${home}/made"
check "the setup finishes" test "${status}" -eq 0
base64 -i "${made}/distribution.cer" -o "${made}/certificate.txt"
/usr/bin/openssl x509 -inform DER -in "${made}/distribution.cer" -out "${made}/certificate.pem"
/usr/bin/openssl x509 -in "${made}/certificate.pem" -noout -pubkey > "${made}/public.pem"
/usr/bin/openssl rsa -in "${secrets}/SIGNING_KEY" -pubout -out "${made}/derived.pem" 2> /dev/null
echo "upload key" > "${made}/upload-key.txt"
echo "TESTKEY123" > "${made}/key-id.txt"
echo "${ISSUER}" > "${made}/issuer.txt"
check "the signing key belongs to the certificate" same_text "${made}/public.pem" "${made}/derived.pem"
check "the certificate is stored" same_text "${secrets}/SIGNING_CERTIFICATE" "${made}/certificate.txt"
check "the profile is stored" test -s "${secrets}/PROVISIONING_PROFILE"
check "the upload key is stored" same_text "${secrets}/UPLOAD_KEY" "${made}/upload-key.txt"
check "the ID of the upload key is stored" same_text "${secrets}/UPLOAD_KEY_ID" "${made}/key-id.txt"
check "the issuer is stored" same_text "${secrets}/UPLOAD_KEY_ISSUER" "${made}/issuer.txt"
check "no key is left in the downloads" no_file_in "${home}/Downloads"

run_upload "${CONTAINER}"
fingerprint="$(/usr/bin/openssl x509 -in "${made}/certificate.pem" -noout -fingerprint -sha1)"
fingerprint="${fingerprint#*=}"
fingerprint="${fingerprint//:/}"
plutil -convert json "${made}/options.plist"
check "the upload finishes" test "${status}" -eq 0
check "a certificate that ends soon gives a warning" output_has "::warning::The signing certificate expires"
check "the log hides the team" output_has "::add-mask::TEAM123456"
check "Xcode finds the signing key" grep --quiet "${fingerprint}" "${made}/identities.txt"
check "Xcode signs with the right certificate" \
    grep --quiet "\"signingCertificate\":\"${fingerprint}\"" "${made}/options.plist"
check "Xcode signs with the right profile" \
    grep --quiet "\"${APP}\":\"11111111-2222-4333-8444-555555555555\"" "${made}/options.plist"
check "Xcode finds the profile" grep --quiet "11111111-2222-4333-8444-555555555555" "${made}/profiles.txt"
check "the app is uploaded with the ID of the key" \
    grep --quiet "ShedLight.ipa --api-key TESTKEY123 --api-issuer ${ISSUER}" "${made}/upload.txt"
check "the app is uploaded with the key" same_text "${made}/uploaded-with.txt" "${made}/upload-key.txt"
check "no profile is left on the Mac" no_file_in "${home}/Library/Developer"
IFS= read -r keychain < "${made}/keychains.txt"
keychain="${keychain#*\"}"
check "no keychain is left on the Mac" test ! -e "${keychain%\"*}"

echo "Case: Apple refuses the build"
export UPLOAD_RESULT="UPLOAD FAILED with 1 error"
run_upload "${CONTAINER}"
unset UPLOAD_RESULT
check "the upload fails" test "${status}" -ne 0
check "the reason is named" output_has "App Store Connect did not accept the build"

echo "Case: the app loses its iCloud container in the export"
rm -f "${made}/upload.txt"
run_upload iCloud.com.example.other
check "the upload stops" test "${status}" -ne 0
check "the reason is named" output_has "The signed app may not use its folder in iCloud"
check "nothing is uploaded" test ! -e "${made}/upload.txt"

echo "Case: only the profile is new"
find "${secrets}" -type f -delete
run_setup "${APP}" "${CONTAINER}" 2098-01-01 profile
check "the setup finishes" test "${status}" -eq 0
check "the new profile is stored" test -s "${secrets}/PROVISIONING_PROFILE"
rm -f "${secrets}/PROVISIONING_PROFILE"
check "the other secrets stay as they are" no_file_in "${secrets}"
check "nothing is left in the downloads" no_file_in "${home}/Downloads"

echo "Case: the profile lacks the iCloud container"
run_setup "${APP}" iCloud.com.example.other 2099-01-01 profile
check "the setup stops" test "${status}" -ne 0
check "the setup names the container" output_has "does not allow the iCloud container ${CONTAINER}"
check "nothing is stored" no_file_in "${secrets}"

echo "Case: the profile is for another app"
prepare other-app
run_setup com.example.other "${CONTAINER}" 2099-01-01
check "the setup stops" test "${status}" -ne 0
check "the setup names the right app" output_has "not for ${APP}"
check "nothing is stored" no_file_in "${home}/secrets"
check "nothing is left in the downloads" no_file_in "${home}/Downloads"

echo "Case: GitHub refuses a secret"
prepare refused
export REFUSED_SECRET=UPLOAD_KEY
run_setup "${APP}" "${CONTAINER}" 2099-01-01
unset REFUSED_SECRET
check "the setup stops" test "${status}" -ne 0
check "no key is left in the downloads" no_file_in "${home}/Downloads"
check "the key to revoke is named" output_has "The key TESTKEY123 cannot be downloaded again"

echo "Case: the profile has expired"
prepare expired
run_setup "${APP}" "${CONTAINER}" 2020-01-01
check "the setup finishes" test "${status}" -eq 0
run_upload "${CONTAINER}"
check "the upload stops" test "${status}" -ne 0
check "the reason is named" output_has "The provisioning profile has expired"
check "nothing is uploaded" test ! -e "${home}/made/upload.txt"

echo "Case: a secret is missing"
prepare missing
run /bin/bash "${scripts}/upload-to-testflight.sh" "${home}"
check "the upload stops" test "${status}" -ne 0
check "the missing secret is named" output_has "SIGNING_KEY: is missing"

printf '%s checks passed.\n' "${passed}"
