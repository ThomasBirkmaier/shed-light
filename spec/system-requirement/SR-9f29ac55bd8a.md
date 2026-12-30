---
id: f88f0524-667b-4e74-805a-9f29ac55bd8a
type: system-requirement
status: approved
title: Show the licenses of libraries
rationale: The licenses demand that their text goes along with every copy of the library.
requirement-type: functional
acceptance-criteria:
  - key: t9sx
    text: Given the settings, when the drummer opens the licenses, then the screen shows the name, the version and the full license of each library that the app contains.
  - key: d9z8
    text: Given a library whose source stands in the repository, when the app shows its license, then the text is word for word the one beside this source, and no such library is missing.
verification-method: test
derives-from:
  - { id: c986a2f8-39e0-4309-8783-ddc3ea074c83, version: n2:246c6a3fc01badd2, title: See whose work the app contains }
status-version: n2:75f255999712913a
---

The app must show the name, the version and the full license of each library that it contains, word for word.
