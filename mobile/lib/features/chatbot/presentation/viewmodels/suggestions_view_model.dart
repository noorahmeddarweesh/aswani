import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/result/result.dart';
import '../../../places/places_providers.dart';
import '../../chatbot_providers.dart';
import '../../domain/entities/recommendation.dart';

class SuggestionsState {
  const SuggestionsState({required this.page, this.isLoadingMore = false});

  final RecommendationPage page;
  final bool isLoadingMore;

  SuggestionsState copyWith({RecommendationPage? page, bool? isLoadingMore}) =>
      SuggestionsState(
        page: page ?? this.page,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      );
}

class SuggestionsViewModel extends AsyncNotifier<SuggestionsState> {
  SuggestionsViewModel(this._interest, this._query);

  final String _query;

  final String _interest;
  bool _loadingMore = false;

  @override
  Future<SuggestionsState> build() => _fetchPage(page: 1);

  Future<SuggestionsState> _fetchPage({required int page}) async {
    final result = await ref
        .read(recommendationsRepositoryProvider)
        .getRecommendations(
          query: _query.isEmpty ? null : _query,
          interest: _interest.isEmpty
              ? null
              : RecommendationInterest.fromWire(_interest),
          page: page,
          limit: 10,
        );
    return switch (result) {
      Success(:final value) => SuggestionsState(page: value),
      Error(:final failure) => throw failure,
    };
  }

  Future<void> retry() async {
    if (state.hasError) state = const AsyncLoading();
    final next = await AsyncValue.guard(() => _fetchPage(page: 1));
    if (ref.mounted) state = next;
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null ||
        !current.page.hasMore ||
        _loadingMore ||
        current.isLoadingMore) {
      return;
    }

    _loadingMore = true;
    state = AsyncValue.data(current.copyWith(isLoadingMore: true));
    final result = await ref
        .read(recommendationsRepositoryProvider)
        .getRecommendations(
          query: _query.isEmpty ? null : _query,
          interest: _interest.isEmpty
              ? null
              : RecommendationInterest.fromWire(_interest),
          page: current.page.page + 1,
          limit: current.page.limit,
        );
    _loadingMore = false;
    if (!ref.mounted) return;

    if (result case Success(:final value)) {
      final existingIds = current.page.items
          .map((item) => item.place.id)
          .toSet();
      final newItems = value.items
          .where((item) => !existingIds.contains(item.place.id))
          .toList();
      state = AsyncValue.data(
        current.copyWith(
          page: RecommendationPage(
            items: [...current.page.items, ...newItems],
            page: value.page,
            limit: value.limit,
            total: value.total,
            totalPages: value.totalPages,
          ),
          isLoadingMore: false,
        ),
      );
    } else {
      state = AsyncValue.data(current.copyWith(isLoadingMore: false));
    }
  }

  Future<void> toggleBookmark(String placeId) async {
    final current = state.value;
    final item = current?.page.items
        .where((item) => item.place.id == placeId)
        .firstOrNull;
    if (current == null || item == null) return;

    final result = await ref
        .read(placesRepositoryProvider)
        .setBookmark(placeId, saved: !item.place.isBookmarked);
    if (!ref.mounted) return;
    if (result case Success(:final value)) {
      state = AsyncValue.data(
        current.copyWith(
          page: RecommendationPage(
            items: [
              for (final recommendation in current.page.items)
                recommendation.place.id == placeId
                    ? RecommendationItem(
                        place: value,
                        locationLabel: recommendation.locationLabel,
                        reason: recommendation.reason,
                        reasonSource: recommendation.reasonSource,
                      )
                    : recommendation,
            ],
            page: current.page.page,
            limit: current.page.limit,
            total: current.page.total,
            totalPages: current.page.totalPages,
          ),
        ),
      );
    }
  }
}
