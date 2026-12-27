class StopDto {
  const StopDto({
    required this.id,
    required this.placeId,
    required this.period,
    required this.suggestedTime,
    required this.name,
    required this.locationLabel,
    required this.description,
    required this.image,
    required this.latitude,
    required this.longitude,
  });

  factory StopDto.fromJson(Map<String, dynamic> json) => StopDto(
    id: json['id'] as String,
    placeId: json['place_id'] as String,
    period: json['period'] as String,
    suggestedTime: json['suggested_time'] as String,
    name: json['name'] as String,
    locationLabel: json['location_label'] as String,
    description: json['description'] as String,
    image: json['image'] as String,
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
  );

  final String id;
  final String placeId;
  final String period;
  final String suggestedTime;
  final String name;
  final String locationLabel;
  final String description;
  final String image;
  final double latitude;
  final double longitude;
}

class ItineraryDayDto {
  const ItineraryDayDto({required this.day, required this.stops});

  factory ItineraryDayDto.fromJson(Map<String, dynamic> json) =>
      ItineraryDayDto(
        day: json['day'] as int,
        stops: [
          for (final stop in json['stops'] as List<dynamic>)
            StopDto.fromJson(stop as Map<String, dynamic>),
        ],
      );

  final int day;
  final List<StopDto> stops;
}

class ItineraryDto {
  const ItineraryDto({
    required this.id,
    required this.title,
    required this.conversationId,
    required this.dayCount,
    required this.isSaved,
    required this.createdAt,
    required this.updatedAt,
    required this.days,
  });

  factory ItineraryDto.fromJson(Map<String, dynamic> json) => ItineraryDto(
    id: json['id'] as String,
    title: json['title'] as String,
    conversationId: json['conversation_id'] as String?,
    dayCount: json['day_count'] as int,
    isSaved: json['is_saved'] as bool,
    createdAt: json['created_at'] as String,
    updatedAt: json['updated_at'] as String,
    days: [
      for (final day in json['days'] as List<dynamic>)
        ItineraryDayDto.fromJson(day as Map<String, dynamic>),
    ],
  );

  final String id;
  final String title;
  final String? conversationId;
  final int dayCount;
  final bool isSaved;
  final String createdAt;
  final String updatedAt;
  final List<ItineraryDayDto> days;
}
