import '../../domain/entities/itinerary.dart';
import '../models/itinerary_dto.dart';

extension StopMapper on StopDto {
  ItineraryStop toEntity() => ItineraryStop(
    id: id,
    placeId: placeId,
    period: StopPeriod.fromWire(period),
    suggestedTime: suggestedTime,
    name: name,
    locationLabel: locationLabel,
    description: description,
    image: image,
    latitude: latitude,
    longitude: longitude,
  );
}

extension ItineraryMapper on ItineraryDto {
  Itinerary toEntity() => Itinerary(
    id: id,
    title: title,
    conversationId: conversationId,
    dayCount: dayCount,
    isSaved: isSaved,
    createdAt: createdAt,
    updatedAt: updatedAt,
    days: [
      for (final day in days)
        ItineraryDay(
          day: day.day,
          stops: day.stops.map((stop) => stop.toEntity()).toList(),
        ),
    ],
  );
}
