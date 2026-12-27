enum StopPeriod {
  morning,
  afternoon,
  evening;

  static StopPeriod fromWire(String value) => values.firstWhere(
    (period) => period.name == value,
    orElse: () => StopPeriod.morning,
  );

  String get wire => name;
}

class ItineraryStop {
  const ItineraryStop({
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

  final String id;
  final String placeId;
  final StopPeriod period;
  final String suggestedTime;
  final String name;
  final String locationLabel;
  final String description;
  final String image;
  final double latitude;
  final double longitude;
}

class ItineraryDay {
  const ItineraryDay({required this.day, required this.stops});

  final int day;
  final List<ItineraryStop> stops;

  ItineraryDay copyWith({List<ItineraryStop>? stops}) =>
      ItineraryDay(day: day, stops: stops ?? this.stops);
}

class Itinerary {
  const Itinerary({
    required this.id,
    required this.title,
    required this.conversationId,
    required this.dayCount,
    required this.isSaved,
    required this.createdAt,
    required this.updatedAt,
    required this.days,
  });

  final String id;
  final String title;
  final String? conversationId;
  final int dayCount;
  final bool isSaved;
  final String createdAt;
  final String updatedAt;
  final List<ItineraryDay> days;

  Itinerary copyWith({bool? isSaved, List<ItineraryDay>? days}) => Itinerary(
    id: id,
    title: title,
    conversationId: conversationId,
    dayCount: dayCount,
    isSaved: isSaved ?? this.isSaved,
    createdAt: createdAt,
    updatedAt: updatedAt,
    days: days ?? this.days,
  );

  Itinerary withAddedStop(int day, ItineraryStop stop, {int? position}) {
    final index = days.indexWhere((item) => item.day == day);
    final nextStops = index == -1
        ? <ItineraryStop>[stop]
        : [...days[index].stops];
    if (index != -1) {
      if (position == null || position >= nextStops.length) {
        nextStops.add(stop);
      } else {
        nextStops.insert(position.clamp(0, nextStops.length), stop);
      }
    }
    final nextDays = index == -1
        ? [...days, ItineraryDay(day: day, stops: nextStops)]
        : [
            for (final item in days)
              item.day == day ? item.copyWith(stops: nextStops) : item,
          ];
    return copyWith(days: nextDays);
  }

  Itinerary withRemovedStop(String stopId) => copyWith(
    days: [
      for (final item in days)
        item.copyWith(
          stops: item.stops.where((stop) => stop.id != stopId).toList(),
        ),
    ],
  );

  Itinerary withReplacedStop(ItineraryStop stop) => copyWith(
    days: [
      for (final item in days)
        item.copyWith(
          stops: [
            for (final existing in item.stops)
              existing.id == stop.id ? stop : existing,
          ],
        ),
    ],
  );
}
