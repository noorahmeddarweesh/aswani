import '../../../places/domain/entities/place.dart';

enum RecommendationInterest {
  history,
  nubian,
  nature,
  food,
  activities;

  static RecommendationInterest fromWire(String? value) => values.firstWhere(
    (interest) => interest.name == value,
    orElse: () => RecommendationInterest.history,
  );

  String get wire => name;
}

class RecommendationItem {
  const RecommendationItem({
    required this.place,
    required this.locationLabel,
    required this.reason,
    this.reasonSource,
  });

  final Place place;
  final String locationLabel;
  final String reason;
  final String? reasonSource;
}

class RecommendationPage {
  const RecommendationPage({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
  });

  final List<RecommendationItem> items;
  final int page;
  final int limit;
  final int total;
  final int totalPages;

  bool get hasMore => page < totalPages;
}
