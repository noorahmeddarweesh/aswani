import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../models/itinerary_dto.dart';
import 'itineraries_datasource.dart';

class ItinerariesRemoteDataSource implements ItinerariesDataSource {
  ItinerariesRemoteDataSource(this._client);

  final Dio _client;

  Options get _longRequest =>
      Options(receiveTimeout: aiReceiveTimeout);

  @override
  Future<ItineraryDto> getItinerary(String id) => apiCall(() async {
    final response = await _client.get<Map<String, dynamic>>(
      '/ai/itineraries/${Uri.encodeComponent(id)}',
      options: _longRequest,
    );
    return ItineraryDto.fromJson(
      response.data!['data'] as Map<String, dynamic>,
    );
  });

  @override
  Future<ItineraryDto> regenerate(String id, {String? instruction}) =>
      apiCall(() async {
        final response = await _client.post<Map<String, dynamic>>(
          '/ai/itineraries/${Uri.encodeComponent(id)}/regenerate',
          data: {'instruction': ?instruction},
          options: _longRequest,
        );
        return ItineraryDto.fromJson(
          response.data!['data'] as Map<String, dynamic>,
        );
      });

  @override
  Future<StopDto> addStop(
    String id, {
    required String placeId,
    int? day,
    required String period,
    int? position,
  }) => apiCall(() async {
    final response = await _client.post<Map<String, dynamic>>(
      '/ai/itineraries/${Uri.encodeComponent(id)}/stops',
      data: {
        'place_id': placeId,
        'day': ?day,
        'period': period,
        'position': ?position,
      },
      options: _longRequest,
    );
    return StopDto.fromJson(response.data!['data'] as Map<String, dynamic>);
  });

  @override
  Future<void> deleteStop(String id, String stopId) => apiCall(() async {
    await _client.delete<void>(
      '/ai/itineraries/${Uri.encodeComponent(id)}/stops/${Uri.encodeComponent(stopId)}',
      options: _longRequest,
    );
  });

  @override
  Future<StopDto> replaceStop(String id, String stopId) => apiCall(() async {
    final response = await _client.post<Map<String, dynamic>>(
      '/ai/itineraries/${Uri.encodeComponent(id)}/stops/${Uri.encodeComponent(stopId)}/replace',
      options: _longRequest,
    );
    return StopDto.fromJson(response.data!['data'] as Map<String, dynamic>);
  });

  @override
  Future<void> setSaved(String id, {required bool saved}) => apiCall(() async {
    final path = '/ai/itineraries/${Uri.encodeComponent(id)}/save';
    if (saved) {
      await _client.post<void>(path, options: _longRequest);
    } else {
      await _client.delete<void>(path, options: _longRequest);
    }
  });
}
