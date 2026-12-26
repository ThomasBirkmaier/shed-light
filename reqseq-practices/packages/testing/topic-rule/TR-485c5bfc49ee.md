---
id: 709faa2d-71fe-4f9b-b055-485c5bfc49ee
type: topic-rule
status: draft
title: Every test asserts
rationale: A test without a check passes whatever the code does, so it gives false confidence.
requirement-type: constraint
acceptance-criteria:
  - key: c658
    text: The test run fails a test that ends without an assertion.
packages:
  - { id: 0127cc25-a364-4d3d-83cb-f844b9feaf6b, version: n2:64e4f4caf990dcfa, title: Testing }
verification-method: inspection
explanation: Each test really checks something. A test that only runs code and checks nothing fails instead of looking green.
derives-from:
  - { id: 6647783b-ac22-4d46-a20c-17f713fe9439, version: n2:3ac60cfe190f9e6b, repository: moments }
---

Every test checks at least one result.
