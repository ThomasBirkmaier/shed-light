---
id: cb4d6b2a-1a0e-4210-a74a-ce294fff81ed
type: topic-rule
status: draft
title: One obligation per requirement
rationale: Only an obligation that stands alone and in one place can be met, approved or dropped on its own.
requirement-type: constraint
acceptance-criteria:
  - key: pppj
    text: Every requirement text of the product states one obligation and no second one, neither in another sentence nor joined by a word such as "and" or "or".
  - key: h89d
    text: No two requirements of the product state the same obligation; cases of one obligation, such as the kinds of wrong input that one refusal covers, are acceptance criteria of one requirement.
packages:
  - { id: a211055a-e672-4089-a369-343df98a776d, version: n2:350904b5bea90cec, title: Requirement writing }
verification-method: inspection
explanation: Each requirement asks for one thing, and what belongs to it stands with it. People can test, approve or drop each thing on its own, and the list of requirements stays short enough to read.
derives-from:
  - { id: f2bfaa18-4fcd-4271-baf6-9fee8bf1b6b0, version: n2:391b95aacb12691a, repository: moments }
---

Requirements and obligations of the product match one to one.
