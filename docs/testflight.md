# TestFlight

Every change of the app on `main` becomes a build in TestFlight. The workflow
`.github/workflows/testflight.yml` does it in two jobs:

1. **Archive** builds the app without a certificate. It has no access to any key.
2. **Upload** signs the archive and uploads it. It runs no code of the app.

A build has the version from `Configuration/Shared.xcconfig` and the number of
the workflow run, such as `12.1` for the first attempt of run 12. TestFlight
refuses a number twice. After a failed upload, choose "Re-run all jobs": only
that builds an archive with a new number.

Apple takes no more builds of a version that it has approved for the App Store.
After that, the next change of the app has to raise `MARKETING_VERSION` in that
file, such as to `1.0.1`. A new attempt does not help.

## Keys

The keys are secrets of the GitHub environment `testflight`, which only the
branch `main` can use.

| Secret | What it is |
| --- | --- |
| `SIGNING_KEY` | Private key of the certificate |
| `SIGNING_CERTIFICATE` | Apple Distribution certificate |
| `PROVISIONING_PROFILE` | App Store Connect profile of the app |
| `UPLOAD_KEY` | App Store Connect API key with the role Developer |
| `UPLOAD_KEY_ID` | ID of that API key |
| `UPLOAD_KEY_ISSUER` | Issuer ID of the team |

The workflow signs with a certificate of its own, because signing in Apple's
cloud needs an API key with the role Admin. A key with the role Developer can
upload a build, but cannot manage people or contracts.

## Create or renew the keys

Certificate and profile end after a year. The workflow warns 30 days before and
fails after that. To create or renew the keys, run this on a Mac:

```sh
scripts/set-up-signing.sh
```

The script opens each page that it needs, says what to do there, stores the
secrets and deletes the files. Afterwards, revoke the old certificate in the
[developer account](https://developer.apple.com/account/resources/certificates/list)
and the old key in
[App Store Connect](https://appstoreconnect.apple.com/access/integrations/api).

Apple wants a new profile after each change of what the app may use. For that,
`scripts/set-up-signing.sh profile` renews only the profile. The other keys stay.

If a key may have leaked, revoke it there first and then run the script.

## Use of iCloud

A folder of the app in iCloud Drive needs Apple's permission. It is set up once
in the developer account:

1. Register the [iCloud container](https://developer.apple.com/account/resources/identifiers/list/cloudContainer)
   `iCloud.com.thomasbirkmaier.shedlight`. Its name cannot change later.
2. Open the [identifier of the app](https://developer.apple.com/account/resources/identifiers/list),
   switch on iCloud with "Include CloudKit support" and assign the container. The
   other choice there makes a profile of an old kind that names no container.
3. Run `scripts/set-up-signing.sh profile`. The second step has made the old
   profile invalid, so no upload works until this one is stored.

The container stands in `Configuration/ShedLight.entitlements`, in
`Configuration/Info.plist` and in `CloudFolder`. The upload fails if the signed
app has lost it.

## Privacy manifest

Apple wants a reason for each use of certain functions of iOS, such as the time
of a file. `App/PrivacyInfo.xcprivacy` gives them. A change that uses another
function of
[Apple's list](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api)
adds its reason there, or App Store Connect can refuse the build.
