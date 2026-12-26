---
id: 96b05f3f-9489-4498-bfb4-d7ff94c9ee52
type: topic-rule
status: draft
title: Distribution within the licenses
rationale: An agent picks a component for what it does and overlooks its license; whoever holds the rights can then stop the distribution, and replacing the component costs most after the code builds on it.
requirement-type: constraint
acceptance-criteria:
  - key: yxsd
    text: A list in the repository, or generated from it, names every third-party component that the project distributes or plans to distribute, with the license that the project holds for it or the reason why it needs none; a component is any code or content made by others, such as a copied snippet, a font, a sound or a library, also one that another library or a build tool brings along.
  - key: ghr2
    text: Each of these licenses permits every way in which the project distributes the component or plans to, such as in a paid app in an app store or as a file in a public repository.
  - key: zzj8
    text: Each distribution meets every condition that these licenses set for it, such as showing a copyright notice or offering source code.
packages:
  - { id: b3e282fe-4879-495e-999a-ef65227ce212, version: n2:20dd7d6b3a069950, title: License compliance }
verification-method: inspection
explanation: An agent finds a library that does exactly what is needed, but its license does not allow it in an app store. The agent sees that before it builds on the library, not on the day of the release.
derives-from:
  - { id: c38b8fe7-4e28-43b3-8ece-fc81446b4f8b, version: n2:d2a494dd8ed76716, repository: moments }
  - { id: 6647783b-ac22-4d46-a20c-17f713fe9439, version: n2:3ac60cfe190f9e6b, repository: moments }
  - { id: df587a1f-e070-41e6-aa56-057b93bb6b6b, version: n2:7d2bd31013d31894, repository: moments }
---

The project distributes every third-party component only as its license permits.
