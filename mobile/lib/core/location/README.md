# Location

Check-in at a place, shared by the Passport and Hidden Gems:

- `geo.dart`: `GeoPoint` and `distanceInMeters` (haversine).
- `location_service.dart`: reads the phone's position once.
  `locationServiceProvider` is the only place that picks the
  implementation (`GeolocatorLocationService`, which asks for permission
  the first time); tests override it with a fake.
- `check_in.dart`: `CheckInProof` (GPS position or the code shown at the
  place), `CheckInArea` (point + radius, 300 m by default) and the code rule.

The app checks the distance first so the user knows before sending; the
server checks it again (contract v0.4).
