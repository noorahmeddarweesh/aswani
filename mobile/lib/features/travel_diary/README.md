# Travel Diary

**Status:** done (Sprint 3), mock + remote (contract v0.4 proposal,
Travel Diary).
**Owner:** Noor Ahmed

"+" > Travel Diary ("My Aswan Memories"): the user's private journal.
Counts (memories, places, photos), "Create New Memory", a travel timeline
(newest visit first, a page at a time) and a photo album.

A memory: photos (up to 8), a title, a story, the place and the day of
the visit, and tags (Nile, Culture, History, Slow moments). It can be
edited (keeping or removing old photos, adding new ones), shared as text,
or deleted after a confirmation.

Rules (`MemoryRules`, checked here and again by the server):

- Title 3 to 80 characters; story up to 2000; place 2 to 80.
- Visit day required, not in the future, not before 2000.
- Up to 8 photos in all; each follows the upload rules (jpg, png or
  webp, 5 MB at most).

Memories are private: only their author can read them (the server returns
`404 MEMORY_NOT_FOUND` for anyone else's).
