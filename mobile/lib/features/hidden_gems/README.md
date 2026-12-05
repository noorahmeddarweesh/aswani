# Hidden Gems

**Status:** done (Sprint 3), mock + remote (contract v0.4 proposal,
Hidden Gems).
**Owner:** Noor Ahmed

"+" > Hidden Gems: a featured gem ("Discover the hidden side of Aswan"),
discovery progress, the kinds of gems (Hidden nature, Nubian corners,
Local food, Quiet Nile) and nearby gems.

The hunt, per gem:

1. Teaser: "A destination waiting to be found" (`GemStatus.hunting`).
2. Clues, one at a time (`POST /gems/{id}/clues`).
3. With every clue out (`clues_revealed`), reveal the destination
   (`POST /gems/{id}/reveal`): story, highlights and an approximate area.
4. Check in there, by GPS or the place code (shared `CheckInCard`), to
   discover it (`discovered`) and earn its XP once.

The server never sends a clue before it is revealed, nor the destination
before every clue is out, so the hunt cannot be read from the app. The
mock accepts `SYENU-DEMO` as the place code, for demos away from Aswan.
