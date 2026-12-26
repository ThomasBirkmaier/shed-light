---
id: 2bc79824-c557-474e-8cfa-b78fb3dd1fcb
type: topic-rule
status: draft
title: Typed commit summary
rationale: Without the kind and the effect in the first line, a reader opens commit after commit to find a change, and release notes cannot be drawn from the history.
requirement-type: constraint
acceptance-criteria:
  - key: q3mz
    text: The first line of each commit message starts with a kind of change, such as fix or feature, followed by what the change does.
packages:
  - { id: 56fa3af6-4e68-4bbe-97c6-b6d4e662fe36, version: n2:dab42a593f4ccb75, title: Commit messages }
verification-method: inspection
explanation: Every commit starts with a short line that says what kind of change it is and what it does. The history reads like a list of changes.
derives-from:
  - { id: df587a1f-e070-41e6-aa56-057b93bb6b6b, version: n2:7d2bd31013d31894, repository: moments }
---

The first line of every commit message names the kind of change and what it does.
