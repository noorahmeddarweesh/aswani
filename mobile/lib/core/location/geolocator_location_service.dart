import 'dart:async';

import 'package:geolocator/geolocator.dart';

import 'geo.dart';
import 'location_service.dart';

/// Reads the position with the `geolocator` plugin, asking for permission
/// the first time (only when the user taps "Check my location").
class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService({
    this.timeLimit = const Duration(seconds: 15),
  });

  final Duration timeLimit;

  @override
  Future<LocationResult> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationUnavailable(LocationProblem.off);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return const LocationUnavailable(LocationProblem.denied);
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: timeLimit,
        ),
      );
      return LocationFix(
        GeoPoint(p.latitude, p.longitude),
        accuracyMeters: p.accuracy,
      );
    } on TimeoutException {
      return const LocationUnavailable(LocationProblem.timeout);
    } on LocationServiceDisabledException {
      return const LocationUnavailable(LocationProblem.off);
    } on PermissionDeniedException {
      return const LocationUnavailable(LocationProblem.denied);
    } on Exception {
      // No plugin on this platform, or the platform refused.
      return const LocationUnavailable(LocationProblem.unsupported);
    }
  }
}
