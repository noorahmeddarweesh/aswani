import '../models/itinerary_dto.dart';

abstract interface class ItinerariesDataSource {
  Future<ItineraryDto> getItinerary(String id);

  Future<ItineraryDto> regenerate(String id, {String? instruction});

  Future<StopDto> addStop(
    String id, {
    required String placeId,
    int? day,
    required String period,
    int? position,
  });

  Future<void> deleteStop(String id, String stopId);

  Future<StopDto> replaceStop(String id, String stopId);

  Future<void> setSaved(String id, {required bool saved});
}
