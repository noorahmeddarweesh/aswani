import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'geo.dart';

/// Why the phone's position could not be read.
enum LocationProblem {
  /// Location services are off on the phone.
  off,

  /// The user said no (this time, or for good).
  denied,

  /// This build or device cannot read the position.
  unsupported,

  /// The position did not come in time.
  timeout,
}

sealed class LocationResult {
  const LocationResult();
}

class LocationFix extends LocationResult {
  const LocationFix(this.point, {this.accuracyMeters});

  final GeoPoint point;
  final double? accuracyMeters;
}

class LocationUnavailable extends LocationResult {
  const LocationUnavailable(this.problem);

  final LocationProblem problem;
}

/// Reads the phone's current position once (asking permission first).
abstract interface class LocationService {
  Future<LocationResult> current();
}

/// Used when no location plugin is set up: every check-in uses the code.
class UnsupportedLocationService implements LocationService {
  const UnsupportedLocationService();

  @override
  Future<LocationResult> current() async =>
      const LocationUnavailable(LocationProblem.unsupported);
}

final locationServiceProvider = Provider<LocationService>(
  (ref) => const UnsupportedLocationService(),
);
