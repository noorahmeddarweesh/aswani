import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/upload.dart';
import '../../../../core/pagination/paged.dart';
import 'travel_diary_datasource.dart';

/// Travel Diary endpoints of the real API (contract v0.4, Travel Diary).
class TravelDiaryRemoteDataSource implements TravelDiaryDataSource {
  TravelDiaryRemoteDataSource(this._client);

  final Dio _client;

  Map<String, dynamic> _data(Response<Map<String, dynamic>> r) =>
      r.data!['data'] as Map<String, dynamic>;

  @override
  Future<Map<String, dynamic>> getSummary() => apiCall(
    () async =>
        _data(await _client.get<Map<String, dynamic>>('/diary/summary')),
  );

  @override
  Future<Paged<Map<String, dynamic>>> getMemories({int page = 1}) =>
      apiCall(() async {
        final r = await _client.get<Map<String, dynamic>>(
          '/diary/memories',
          queryParameters: {'page': page, 'limit': kPageSize},
        );
        return Paged.fromJson(r.data!, (e) => e);
      });

  @override
  Future<Map<String, dynamic>> getMemory(String id) => apiCall(
    () async =>
        _data(await _client.get<Map<String, dynamic>>('/diary/memories/$id')),
  );

  @override
  Future<Map<String, dynamic>> create(
    Map<String, Object?> fields,
    List<UploadFile> photos,
  ) => apiCall(
    () async => _data(
      await _client.post<Map<String, dynamic>>(
        '/diary/memories',
        data: buildFormData(
          fields: fields,
          filesField: 'photos',
          files: photos,
        ),
      ),
    ),
  );

  @override
  Future<Map<String, dynamic>> update(
    String id,
    Map<String, Object?> fields,
    List<UploadFile> photos,
  ) => apiCall(
    () async => _data(
      await _client.patch<Map<String, dynamic>>(
        '/diary/memories/$id',
        data: buildFormData(
          fields: fields,
          filesField: 'photos',
          files: photos,
        ),
      ),
    ),
  );

  @override
  Future<void> delete(String id) =>
      apiCall(() => _client.delete<void>('/diary/memories/$id'));
}
