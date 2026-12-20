import '../../../../core/network/upload.dart';
import '../../../../core/pagination/paged.dart';

/// Travel Diary endpoints (contract v0.4, Travel Diary). JSON in, JSON out.
abstract interface class TravelDiaryDataSource {
  Future<Map<String, dynamic>> getSummary();
  Future<Paged<Map<String, dynamic>>> getMemories({int page = 1});
  Future<Map<String, dynamic>> getMemory(String id);

  /// [fields] are the form's text fields (snake_case; lists repeat).
  Future<Map<String, dynamic>> create(
    Map<String, Object?> fields,
    List<UploadFile> photos,
  );
  Future<Map<String, dynamic>> update(
    String id,
    Map<String, Object?> fields,
    List<UploadFile> photos,
  );
  Future<void> delete(String id);
}
