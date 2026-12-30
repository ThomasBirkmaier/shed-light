---
id: 48eeb5ed-f451-478f-8a43-2531ab8df2bd
type: system-requirement
status: approved
title: Send nothing to anyone
rationale: The privacy policy promises it, and the songs of a band are often not published yet. The second reason is assumed.
requirement-type: functional
acceptance-criteria:
  - key: yrzj
    text: "Given the code of the app and of its libraries, when somebody searches it for calls that open a connection to a network, then there are none: only the system carries files, for the folder in iCloud Drive, and only the browser opens web pages."
  - key: scxh
    text: Given the privacy manifest of the app, when somebody reads it, then it names no tracking, no domain for tracking and no data that the app collects.
verification-method: inspection
derives-from:
  - { id: 8fc10136-4157-4de3-b4d7-d97826d8d07e, version: n2:90f39272de53b611, title: Know what happens to the own data }
status-version: n2:fab0d5451e25b717
---

The app must send nothing about the drummer, the songs or the practice to anyone.
