import '../../../../core/result/result.dart';
import '../entities/itinerary.dart';

abstract interface class ItinerariesRepository {
  Future<Result<Itinerary>> getItinerary(String id);

  Future<Result<Itinerary>> regenerate(String id, {String? instruction});

  Future<Result<ItineraryStop>> addStop(
    String id, {
    required String placeId,
    int? day,
    required StopPeriod period,
    int? position,
  });

  Future<Result<void>> deleteStop(String id, String stopId);

  Future<Result<ItineraryStop>> replaceStop(String id, String stopId);

  Future<Result<void>> setSaved(String id, {required bool saved});
}
