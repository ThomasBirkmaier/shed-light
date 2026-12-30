---
id: bd41f781-3381-4401-8d3f-889cec3bb58b
type: system-requirement
status: approved
title: Find songs by their artist
rationale: A drummer who plays in several bands starts with the band and then looks for the song. With the songs of a single artist, the name would stand everywhere and say nothing. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: w8dn
    text: Given a library with songs of one artist, when songs of a second one come in, then the library names both in the order of their names; before, it names none.
  - key: c3vt
    text: Given an artist with an album and a song that is on none, when the drummer opens the page of this artist, then it shows both, tells how many albums and songs of the artist there are, without those of a guest on the album, and lists the songs in the order of their titles.
  - key: m6kz
    text: Given songs of two artists whose notes need no check, when the drummer looks at a page from which songs open, then the line of each song tells its artist and its album, but on the page of the artist only the album, and on that of the album only an artist other than the one of the album; an album tells its artist on the first page.
  - key: r9hp
    text: Given the page of an artist, when the library has no album and no song of this artist any more, then the page closes; another way to write the name in upper and lower case keeps it.
  - key: t5zc
    text: Given an album and songs of an artist, when the drummer enters the name again with other upper and lower case, then the library writes it this way everywhere.
verification-method: test
derives-from:
  - { id: 69012fb7-7c8e-4197-9f34-46de00234f8f, version: n2:1aaa36b5f096b2ca, title: Find the songs of one artist }
status-version: n2:6b05d9d29dc9d8f0
---

As soon as the library has songs of two artists, it must name all artists on its first page. The page of an artist must show the albums and the other songs of this artist. With several artists, each page from which the drummer opens albums or songs must tell their artist, unless the page tells it already or the line of the song says that its notes need a check. The drummer must be able to change the artist of an album or a song by hand.
