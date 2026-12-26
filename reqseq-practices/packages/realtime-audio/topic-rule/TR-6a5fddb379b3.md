---
id: 16557b8b-0d57-4080-b130-6a5fddb379b3
type: topic-rule
status: draft
title: No blocking in the audio callback
rationale: The audio system waits only a few milliseconds for the next piece of audio; code that blocks longer is heard as a crackle, and a test that only compares the sound does not show it.
requirement-type: constraint
acceptance-criteria:
  - key: frt9
    text: On no path does the audio callback, or any code it runs, allocate or release heap memory, access a file, also one mapped into memory, or do anything else that can wait, such as for a lock, another thread, another process or a device; this includes what happens without a visible call, such as releasing the last reference to an object or setting up a value at its first use.
packages:
  - { id: c4003852-f946-46f7-bddd-3b96bf0f8470, version: n2:2325e20c35cd27dc, title: Realtime audio }
verification-method: inspection
explanation: An agent wants to add a log line to the code that produces the sound. Now and then the line would wait for the disk, and the listener would hear a crackle. The line stays out of that code.
derives-from:
  - { id: 6647783b-ac22-4d46-a20c-17f713fe9439, version: n2:3ac60cfe190f9e6b, repository: moments }
  - { id: c38b8fe7-4e28-43b3-8ece-fc81446b4f8b, version: n2:d2a494dd8ed76716, repository: moments }
---

No code that runs in the audio callback can block.
