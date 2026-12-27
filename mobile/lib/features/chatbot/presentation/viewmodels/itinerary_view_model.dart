import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/result/result.dart';
import '../../chatbot_providers.dart';
import '../../domain/entities/itinerary.dart';

class ItineraryViewModel extends AsyncNotifier<Itinerary> {
  ItineraryViewModel(this._id);

  final String _id;

  @override
  Future<Itinerary> build() => _fetch();

  Future<Itinerary> _fetch() async {
    final result = await ref
        .read(itinerariesRepositoryProvider)
        .getItinerary(_id);
    return switch (result) {
      Success(:final value) => value,
      Error(:final failure) => throw failure,
    };
  }

  Future<void> retry() async {
    if (state.hasError) state = const AsyncLoading();
    final next = await AsyncValue.guard(_fetch);
    if (ref.mounted) state = next;
  }

  Future<String?> regenerate() async {
    final result = await ref
        .read(itinerariesRepositoryProvider)
        .regenerate(_id);
    if (!ref.mounted) return null;
    return switch (result) {
      Success(:final value) => () {
        state = AsyncValue.data(value);
        return null;
      }(),
      Error(:final failure) => failure.code,
    };
  }

  Future<String?> addStop({
    required String placeId,
    required int day,
    required StopPeriod period,
    int? position,
  }) async {
    final current = state.value;
    if (current == null) return ErrorCodes.unknown;
    final result = await ref
        .read(itinerariesRepositoryProvider)
        .addStop(
          _id,
          placeId: placeId,
          day: day,
          period: period,
          position: position,
        );
    if (!ref.mounted) return null;
    return switch (result) {
      Success(:final value) => () {
        state = AsyncValue.data(
          current.withAddedStop(day, value, position: position),
        );
        return null;
      }(),
      Error(:final failure) => failure.code,
    };
  }

  Future<String?> deleteStop(String stopId) async {
    final current = state.value;
    if (current == null) return ErrorCodes.unknown;
    final result = await ref
        .read(itinerariesRepositoryProvider)
        .deleteStop(_id, stopId);
    if (!ref.mounted) return null;
    return switch (result) {
      Success() => () {
        state = AsyncValue.data(current.withRemovedStop(stopId));
        return null;
      }(),
      Error(:final failure) => failure.code,
    };
  }

  Future<String?> replaceStop(String stopId) async {
    final current = state.value;
    if (current == null) return ErrorCodes.unknown;
    final result = await ref
        .read(itinerariesRepositoryProvider)
        .replaceStop(_id, stopId);
    if (!ref.mounted) return null;
    return switch (result) {
      Success(:final value) => () {
        state = AsyncValue.data(current.withReplacedStop(value));
        return null;
      }(),
      Error(:final failure) => failure.code,
    };
  }

  Future<String?> toggleSaved() async {
    final current = state.value;
    if (current == null) return ErrorCodes.unknown;
    final result = await ref
        .read(itinerariesRepositoryProvider)
        .setSaved(_id, saved: !current.isSaved);
    if (!ref.mounted) return null;
    return switch (result) {
      Success() => () {
        state = AsyncValue.data(current.copyWith(isSaved: !current.isSaved));
        return null;
      }(),
      Error(:final failure) => failure.code,
    };
  }
}
