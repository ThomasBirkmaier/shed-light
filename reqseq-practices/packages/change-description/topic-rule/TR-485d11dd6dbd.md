---
id: 61c685df-7a7b-46cd-b1ee-485d11dd6dbd
type: topic-rule
status: draft
title: One concern per change
rationale: A change with several concerns is hard to review and cannot be taken back in part.
requirement-type: constraint
acceptance-criteria:
  - key: m40f
    text: No proposed change serves two purposes that could each be reached by a change of its own.
packages:
  - { id: 9b895751-ce41-4cfc-9c04-83047d6bcc5c, version: n2:7469cfb8fcb889ef, title: Change description }
verification-method: inspection
explanation: Each proposed change does one thing. It can be read in one go and undone on its own.
derives-from:
  - { id: c8f7e587-e8ea-4125-a1d5-edfde4b6b530, version: n2:f7d5634d49f382ae, repository: moments }
---

No proposed change serves two purposes that could each be reached by a change of its own.
