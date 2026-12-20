import 'geo.dart';

/// How a visit is proved: the phone's position, or the code shown at the
/// place (printed on a sign or a QR code). The server checks both again.
sealed class CheckInProof {
  const CheckInProof();

  Map<String, dynamic> toJson();
}

class GpsCheckIn extends CheckInProof {
  const GpsCheckIn(this.point, {this.accuracyMeters});

  final GeoPoint point;
  final double? accuracyMeters;

  @override
  Map<String, dynamic> toJson() => {
    'method': 'gps',
    'latitude': point.latitude,
    'longitude': point.longitude,
    'accuracy_m': ?accuracyMeters?.round(),
  };
}

class CodeCheckIn extends CheckInProof {
  const CodeCheckIn(this.code);

  final String code;

  @override
  Map<String, dynamic> toJson() => {'method': 'code', 'code': code};
}

/// Where a check-in counts: a point and a radius around it.
class CheckInArea {
  const CheckInArea(this.center, {this.radiusMeters = defaultRadius});

  static const double defaultRadius = 300;

  final GeoPoint center;
  final double radiusMeters;

  double distanceTo(GeoPoint p) => distanceInMeters(center, p);
  bool contains(GeoPoint p) => distanceTo(p) <= radiusMeters;
}

abstract final class CheckInRules {
  /// Codes look like `SYENU-PHILAE`: letters, digits and dashes.
  static final RegExp codePattern = RegExp(r'^SYENU-[A-Z0-9-]{2,24}$');

  /// Upper case, no spaces: what the user typed, as the server expects it.
  static String normalize(String code) =>
      code.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');

  /// `REQUIRED`, `INVALID` or null.
  static String? checkCode(String code) {
    final c = normalize(code);
    if (c.isEmpty) return 'REQUIRED';
    if (!codePattern.hasMatch(c)) return 'INVALID';
    return null;
  }
}
