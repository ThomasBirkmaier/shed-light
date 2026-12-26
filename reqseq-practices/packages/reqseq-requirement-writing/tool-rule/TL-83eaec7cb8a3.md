---
id: a7f69209-438e-42d2-b834-83eaec7cb8a3
type: tool-rule
status: draft
title: ReqSeq decisions for open points
rationale: ReqSeq lists the decisions that nobody has made yet and shows which requirements hang on each; one decision per point makes that list too long to answer.
requirement-type: constraint
acceptance-criteria:
  - key: h2yv
    text: Each open point stands in the text of an element of the type `decision` in the initial status, as the question to a person with the answer assumed so far, if there is one.
  - key: sym1
    text: Open points about one feature of the product stand in one decision, which holds no others.
  - key: h4m5
    text: Every need or requirement that an open point touches names the decision under `based-on`.
packages:
  - { id: 9ea1ae47-8d4c-45f7-a061-e3cac002f627, version: n2:78e3be4a6453cb09, title: ReqSeq requirement writing }
verification-method: inspection
explanation: In projects with ReqSeq, the open questions stand in one short list, feature by feature, with the answers assumed so far. A person settles the questions about a feature by approving its decision, as it stands or corrected, and ReqSeq shows what depends on it.
derives-from:
  - { id: 28ceed94-0611-4755-9418-55635bbe2d6b, version: n2:1cd301ebbb363c40, repository: requirement-writing }
---

The open points about each feature of the product are one ReqSeq decision in the initial status that the needs and requirements they touch are based on.
