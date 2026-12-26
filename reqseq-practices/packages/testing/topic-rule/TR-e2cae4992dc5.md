---
id: be59246e-2017-4af8-83ca-e2cae4992dc5
type: topic-rule
status: draft
title: Tests in any order
rationale: A test that depends on what an earlier test left behind breaks as soon as the order changes, and hides the shared state that causes it.
requirement-type: constraint
acceptance-criteria:
  - key: w58t
    text: The test run puts the test files and the tests within each file into a random order on every run.
packages:
  - { id: 0127cc25-a364-4d3d-83cb-f844b9feaf6b, version: n2:64e4f4caf990dcfa, title: Testing }
verification-method: inspection
explanation: Each test sets up what it needs itself. A hidden dependence between tests shows up early instead of in a later, unrelated change.
derives-from:
  - { id: 6647783b-ac22-4d46-a20c-17f713fe9439, version: n2:3ac60cfe190f9e6b, repository: moments }
---

Every test passes in any order of the tests.
