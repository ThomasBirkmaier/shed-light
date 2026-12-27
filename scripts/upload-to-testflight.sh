#!/bin/bash
# Signs an archive of the app and uploads it to TestFlight.
#
# scripts/upload-to-testflight.sh <archive>
#
# The keys come from the environment variables SIGNING_KEY, SIGNING_CERTIFICATE,
# PROVISIONING_PROFILE, UPLOAD_KEY, UPLOAD_KEY_ID and UPLOAD_KEY_ISSUER, which
# scripts/set-up-signing.sh stores. The certificate and the profile are in Base64.
set -euo pipefail

readonly SECONDS_PER_DAY=86400
readonly WARNING_DAYS=30
readonly CONTAINERS='com\.apple\.developer\.ubiquity-container-identifiers'
readonly MISSING="is missing. Run scripts/set-up-signing.sh."

# Ends the script with a message.
fail() {
    printf '::error::%s\n' "$1" >&2
    exit 1
}

[[ $# -eq 1 ]] || fail "Usage: scripts/upload-to-testflight.sh <archive>"
[[ "${OSTYPE}" == darwin* ]] || fail "This script needs a Mac."
: "${SIGNING_KEY:?${MISSING}}" "${SIGNING_CERTIFICATE:?${MISSING}}" "${PROVISIONING_PROFILE:?${MISSING}}"
: "${UPLOAD_KEY:?${MISSING}}" "${UPLOAD_KEY_ID:?${MISSING}}" "${UPLOAD_KEY_ISSUER:?${MISSING}}"

archive="$1"
umask 077
folder="$(mktemp -d)"
keychain="${folder}/signing.keychain-db"
installed_profile=""

# Deletes everything that holds a key.
clean_up() {
    security delete-keychain "${keychain}" 2> /dev/null || true
    rm -rf "${folder}"
    if [[ -n "${installed_profile}" ]]; then
        rm -f "${installed_profile}"
    fi
}
trap clean_up EXIT

# Fails if a date has passed, and warns if it is near.
check_expiry() {
    local what="$1" end="$2" now days
    now="$(date +%s)"
    days=$(((end - now) / SECONDS_PER_DAY))
    if ((end <= now)); then
        fail "The ${what} has expired. Run scripts/set-up-signing.sh."
    fi
    if ((days < WARNING_DAYS)); then
        printf '::warning::The %s expires in %s days. Run scripts/set-up-signing.sh.\n' "${what}" "${days}"
    fi
}

echo "Reading the certificate and the profile"
printf '%s\n' "${SIGNING_KEY}" > "${folder}/key.pem"
printf '%s\n' "${UPLOAD_KEY}" > "${folder}/upload-key.p8"
printf '%s' "${SIGNING_CERTIFICATE}" | base64 -D > "${folder}/certificate.cer"
printf '%s' "${PROVISIONING_PROFILE}" | base64 -D > "${folder}/app.mobileprovision"
/usr/bin/openssl x509 -inform DER -in "${folder}/certificate.cer" -out "${folder}/certificate.pem"
/usr/bin/openssl smime -verify -noverify -inform DER -in "${folder}/app.mobileprovision" \
    -out "${folder}/profile.plist" 2> /dev/null

certificate_end="$(/usr/bin/openssl x509 -in "${folder}/certificate.pem" -noout -enddate)"
certificate_end="$(LC_ALL=C date -j -u -f 'notAfter=%b %e %T %Y %Z' "${certificate_end}" +%s)"
check_expiry "signing certificate" "${certificate_end}"
profile_end="$(plutil -extract ExpirationDate raw "${folder}/profile.plist")"
profile_end="$(date -j -u -f '%Y-%m-%dT%H:%M:%SZ' "${profile_end}" +%s)"
check_expiry "provisioning profile" "${profile_end}"

bundle_id="$(plutil -extract ApplicationProperties.CFBundleIdentifier raw "${archive}/Info.plist")"
# The log is public, so it shows the team only as asterisks.
team="$(plutil -extract TeamIdentifier.0 raw "${folder}/profile.plist")"
printf '::add-mask::%s\n' "${team}"
profile_app="$(plutil -extract Entitlements.application-identifier raw "${folder}/profile.plist")"
[[ "${profile_app}" == "${team}.${bundle_id}" ]] || fail "The provisioning profile is for another app."
profile_id="$(plutil -extract UUID raw "${folder}/profile.plist")"
fingerprint="$(/usr/bin/openssl x509 -in "${folder}/certificate.pem" -noout -fingerprint -sha1)"
fingerprint="${fingerprint#*=}"
fingerprint="${fingerprint//:/}"

echo "Preparing the keychain"
password="$(/usr/bin/openssl rand -hex 32)"
/usr/bin/openssl pkcs12 -export -inkey "${folder}/key.pem" -in "${folder}/certificate.pem" \
    -out "${folder}/identity.p12" -passout "pass:${password}"
security create-keychain -p "${password}" "${keychain}"
security set-keychain-settings -t 3600 "${keychain}"
security unlock-keychain -p "${password}" "${keychain}"
security import "${folder}/identity.p12" -k "${keychain}" -P "${password}" -f pkcs12 \
    -T /usr/bin/codesign > /dev/null
security set-key-partition-list -S apple-tool:,apple: -s -k "${password}" "${keychain}" > /dev/null
security list-keychains -d user -s "${keychain}" login.keychain-db

profiles="${HOME}/Library/Developer/Xcode/UserData/Provisioning Profiles"
mkdir -p "${profiles}"
installed_profile="${profiles}/${profile_id}.mobileprovision"
cp "${folder}/app.mobileprovision" "${installed_profile}"

echo "Signing the app"
options="${folder}/options.plist"
plutil -create xml1 "${options}"
plutil -insert method -string app-store-connect "${options}"
plutil -insert destination -string export "${options}"
plutil -insert signingStyle -string manual "${options}"
plutil -insert signingCertificate -string "${fingerprint}" "${options}"
plutil -insert teamID -string "${team}" "${options}"
plutil -insert manageAppVersionAndBuildNumber -bool false "${options}"
plutil -insert provisioningProfiles -dictionary "${options}"
plutil -insert "provisioningProfiles.${bundle_id//./\\.}" -string "${profile_id}" "${options}"
xcodebuild -exportArchive -archivePath "${archive}" -exportPath "${folder}/export" \
    -exportOptionsPlist "${options}"
app="$(find "${folder}/export" -maxdepth 1 -name '*.ipa' -print -quit)"
[[ -n "${app}" ]] || fail "The export has no app."

# Xcode exports the app without an error even if it loses a right on the way. The
# app would then have no folder in iCloud.
unzip -q "${app}" -d "${folder}/app"
codesign --display --entitlements - --xml "${folder}/app/Payload/ShedLight.app" \
    > "${folder}/entitlements.plist" 2> /dev/null
containers="$(plutil -extract "${CONTAINERS}" json -o - "${folder}/entitlements.plist" 2> /dev/null || true)"
[[ "${containers}" == *"\"iCloud.${bundle_id}\""* ]] || fail "The signed app may not use its folder in iCloud."

echo "Uploading the app"
xcrun altool --upload-package "${app}" --api-key "${UPLOAD_KEY_ID}" --api-issuer "${UPLOAD_KEY_ISSUER}" \
    --p8-file-path "${folder}/upload-key.p8" --wait 2>&1 | tee "${folder}/upload.log"
# altool can end without an error although Apple refused the build, and it prints
# lines with ERROR for a build that arrived. Only this line tells them apart.
grep --quiet --fixed-strings "UPLOAD SUCCEEDED with no errors" "${folder}/upload.log" ||
    fail "App Store Connect did not accept the build."
