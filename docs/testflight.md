# TestFlight

Every change of the app on `main` becomes a build in TestFlight. The workflow
`.github/workflows/testflight.yml` does it in two jobs:

1. **Archive** builds the app without a signature. It has no access to any key.
2. **Upload** signs the archive and uploads it. It runs no code of the app.

A build has the version from `Configuration/Shared.xcconfig` and the number of
the workflow run, such as `12.1` for the first attempt of run 12. TestFlight
refuses a number twice. After a failed upload, choose "Re-run all jobs": only
that builds an archive with a new number.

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

If a key may have leaked, revoke it there first and then run the script.
