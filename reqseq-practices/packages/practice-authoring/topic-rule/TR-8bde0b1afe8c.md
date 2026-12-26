---
id: e109822a-3e57-4cd3-a40a-8bde0b1afe8c
type: topic-rule
status: draft
title: One statement per rule
rationale: An agent packs related demands into one sentence; such a rule can only be met, approved or dropped as a whole, and a review easily misses one part.
requirement-type: constraint
acceptance-criteria:
  - key: gs8x
    text: The text cannot be split into two statements that each have a reason of their own.
packages:
  - { id: 93ce15fa-5c5d-4778-a09e-8e9b2c550c7e, version: n2:980b41c58955f7b6, title: Practice authoring }
verification-method: inspection
explanation: When an agent writes a rule, the rule asks for one thing only. People can approve, change or drop each thing on its own.
derives-from:
  - { id: f2bfaa18-4fcd-4271-baf6-9fee8bf1b6b0, version: n2:391b95aacb12691a, repository: moments }
---

The text of every rule states exactly one thing that must hold.
