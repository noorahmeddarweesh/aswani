# SYENU Passport

**Status:** done (Sprint 3), mock + remote (contract v0.4 proposal,
Passport).
**Owner:** Noor Ahmed

"+" > SYENU Passport: the explorer's rank and XP, stamps collected,
places visited and achievements, and the latest stamps. "Explore Passport"
opens the Digital Passport: stamps by collection (Temples, Museums,
Islands, Local Experiences) and the Explorer Achievements tab.

A stamp is collected by checking in at the place (`shared/widgets/
check_in_card.dart`, `core/location/`):

- GPS: the app reads the position and checks it is within the stamp's
  radius (300 m by default) before sending; the server checks again.
- Code: the code on the sign or QR code at the place (`SYENU-PHILAE`).
  The app checks its shape; the server checks it matches the place.

Rules (server, mirrored by the mock): one stamp per place
(`409 ALREADY_COLLECTED`); the stamp's XP is added once; achievements
unlock from collected stamps. The mock also accepts `SYENU-DEMO` for demos
away from Aswan.
