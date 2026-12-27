import '../../../../core/assets/app_images.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/errors/failure.dart';
import '../models/itinerary_dto.dart';
import 'itineraries_datasource.dart';

class ItinerariesMockDataSource implements ItinerariesDataSource {
  ItinerariesMockDataSource({this.delay = const Duration(milliseconds: 400)});

  final Duration delay;

  final List<StopDto> _stops = [
    const StopDto(
      id: 'stop-nubian-museum',
      placeId: 'nubian-museum',
      period: 'morning',
      suggestedTime: '09:00',
      name: 'Nubian Museum',
      locationLabel: 'Aswan',
      description: 'Discover the story of Nubia and its rescued monuments.',
      image: AppImages.nubianMuseum,
      latitude: 24.0818,
      longitude: 32.8877,
    ),
    const StopDto(
      id: 'stop-aswan-souq',
      placeId: 'aswan-souq',
      period: 'afternoon',
      suggestedTime: '14:00',
      name: 'Aswan Souq',
      locationLabel: 'Central Aswan',
      description: 'Browse colourful stalls and meet local artisans.',
      image: AppImages.nubianVillage,
      latitude: 24.0889,
      longitude: 32.8998,
    ),
    const StopDto(
      id: 'stop-nile-corniche',
      placeId: 'nile-corniche',
      period: 'evening',
      suggestedTime: '17:00',
      name: 'Nile Corniche',
      locationLabel: 'Nile Corniche, Aswan',
      description: 'Enjoy the Nile at sunset and the riverside promenade.',
      image: AppImages.elephantineIsland,
      latitude: 24.0864,
      longitude: 32.8994,
    ),
  ];

  bool _isSaved = false;

  static const Map<String, Map<String, dynamic>> _placeData = {
    'nubian-museum': {
      'name': 'Nubian Museum',
      'location_label': 'Aswan',
      'description': 'Discover the story of Nubia and its rescued monuments.',
      'image': AppImages.nubianMuseum,
      'latitude': 24.0818,
      'longitude': 32.8877,
    },
    'philae': {
      'name': 'Philae Temple',
      'location_label': 'Philae Island, Aswan',
      'description': 'Explore an island temple with a timeless Nile view.',
      'image': AppImages.philaeTemple,
      'latitude': 24.0256,
      'longitude': 32.8841,
    },
    'nubian-village': {
      'name': 'Nubian Village',
      'location_label': 'West Bank, Aswan',
      'description': 'Colourful streets, warm welcomes and Nubian stories.',
      'image': AppImages.nubianVillage,
      'latitude': 24.092,
      'longitude': 32.882,
    },
    'elephantine': {
      'name': 'Elephantine Island',
      'location_label': 'Elephantine Island, Aswan',
      'description': 'A green Nile island with easy walks and river views.',
      'image': AppImages.elephantineIsland,
      'latitude': 24.0909,
      'longitude': 32.8893,
    },
  };

  Future<void> _wait() async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
  }

  ItineraryDto _itinerary(String id) => ItineraryDto(
    id: id,
    title: 'Your trip plan in Aswan',
    conversationId: null,
    dayCount: 1,
    isSaved: _isSaved,
    createdAt: '2026-12-19T00:00:00Z',
    updatedAt: '2026-12-19T00:00:00Z',
    days: [ItineraryDayDto(day: 1, stops: List<StopDto>.of(_stops))],
  );

  @override
  Future<ItineraryDto> getItinerary(String id) async {
    await _wait();
    if (id != 'trip-aswan' && id != 'it_01') {
      throw const AppException(
        code: ErrorCodes.itineraryNotFound,
        statusCode: 404,
        message: 'Itinerary not found',
      );
    }
    return _itinerary(id);
  }

  @override
  Future<ItineraryDto> regenerate(String id, {String? instruction}) async {
    await _wait();
    if (id != 'trip-aswan' && id != 'it_01') {
      throw const AppException(
        code: ErrorCodes.itineraryNotFound,
        statusCode: 404,
        message: 'Itinerary not found',
      );
    }
    return _itinerary(id);
  }

  @override
  Future<StopDto> addStop(
    String id, {
    required String placeId,
    int? day,
    required String period,
    int? position,
  }) async {
    await _wait();
    if (id != 'trip-aswan' && id != 'it_01') {
      throw const AppException(
        code: ErrorCodes.itineraryNotFound,
        statusCode: 404,
        message: 'Itinerary not found',
      );
    }
    final place = _placeData[placeId];
    if (place == null) {
      throw const AppException(
        code: ErrorCodes.placeNotFound,
        statusCode: 404,
        message: 'Place not found',
      );
    }
    if (_stops.any((stop) => stop.placeId == placeId)) {
      throw const AppException(
        code: ErrorCodes.stopAlreadyInPlan,
        statusCode: 409,
        message: 'Stop already in plan',
      );
    }
    final stop = StopDto(
      id: 'stop-$placeId-${_stops.length + 1}',
      placeId: placeId,
      period: period,
      suggestedTime: period == 'morning'
          ? '09:00'
          : period == 'afternoon'
          ? '14:00'
          : '17:00',
      name: place['name'] as String,
      locationLabel: place['location_label'] as String,
      description: place['description'] as String,
      image: place['image'] as String,
      latitude: place['latitude'] as double,
      longitude: place['longitude'] as double,
    );
    if (position == null || position >= _stops.length) {
      _stops.add(stop);
    } else {
      _stops.insert(position.clamp(0, _stops.length), stop);
    }
    return stop;
  }

  @override
  Future<void> deleteStop(String id, String stopId) async {
    await _wait();
    _stops.removeWhere((stop) => stop.id == stopId);
  }

  @override
  Future<StopDto> replaceStop(String id, String stopId) async {
    await _wait();
    final index = _stops.indexWhere((stop) => stop.id == stopId);
    if (index == -1) {
      throw const AppException(
        code: ErrorCodes.itineraryNotFound,
        statusCode: 404,
        message: 'Stop not found',
      );
    }
    final current = _stops[index];
    final alternative = _placeData.entries.firstWhere(
      (entry) => entry.key != current.placeId,
      orElse: () => throw const AppException(
        code: ErrorCodes.noAlternativeAvailable,
        statusCode: 409,
        message: 'No alternative available',
      ),
    );
    final place = alternative.value;
    final replacement = StopDto(
      id: current.id,
      placeId: alternative.key,
      period: current.period,
      suggestedTime: current.suggestedTime,
      name: place['name'] as String,
      locationLabel: place['location_label'] as String,
      description: place['description'] as String,
      image: place['image'] as String,
      latitude: place['latitude'] as double,
      longitude: place['longitude'] as double,
    );
    _stops[index] = replacement;
    return replacement;
  }

  @override
  Future<void> setSaved(String id, {required bool saved}) async {
    await _wait();
    _isSaved = saved;
  }
}
