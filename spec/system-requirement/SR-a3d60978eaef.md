---
id: e657c92a-2859-4d44-9a60-a3d60978eaef
type: system-requirement
status: approved
title: Take only what the drummer hands over
rationale: The privacy policy promises it, and practising needs nothing else. The second reason is assumed.
requirement-type: functional
acceptance-criteria:
  - key: p1br
    text: Given the settings with which the app is built, when somebody reads them, then they hold no request for access to photos, contacts, the camera, the microphone or the place of the iPhone.
verification-method: inspection
derives-from:
  - { id: 8fc10136-4157-4de3-b4d7-d97826d8d07e, version: n2:90f39272de53b611, title: Know what happens to the own data }
status-version: n2:2b4faf301d15c79e
---

The app must take from the iPhone only the files and the pictures that the drummer hands over, those in its own folder in iCloud Drive, and which device plays the sound.
