import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/pagination/paged.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/memory.dart';
import '../../travel_diary_providers.dart';

T _value<T>(Result<T> result) => switch (result) {
  Success(:final value) => value,
  Error(:final failure) => throw failure,
};

final diarySummaryProvider = FutureProvider.autoDispose<DiarySummary>(
  (ref) async =>
      _value(await ref.read(travelDiaryRepositoryProvider).getSummary()),
);

/// The memories, newest visit first, a page at a time.
class DiaryViewModel extends AsyncNotifier<Paged<Memory>> {
  bool _loadingMore = false;

  @override
  Future<Paged<Memory>> build() async =>
      _value(await ref.read(travelDiaryRepositoryProvider).getMemories());

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || _loadingMore) return;
    _loadingMore = true;
    final result = await ref
        .read(travelDiaryRepositoryProvider)
        .getMemories(page: current.page + 1);
    _loadingMore = false;
    if (!ref.mounted) return;
    if (result case Success(:final value)) {
      final seen = {for (final m in current.items) m.id};
      state = AsyncData(
        Paged(
          items: [
            ...current.items,
            ...value.items.where((m) => !seen.contains(m.id)),
          ],
          page: value.page,
          totalPages: value.totalPages,
          total: value.total,
        ),
      );
    }
  }
}

final diaryProvider =
    AsyncNotifierProvider.autoDispose<DiaryViewModel, Paged<Memory>>(
      DiaryViewModel.new,
    );

final memoryProvider = FutureProvider.autoDispose.family<Memory, String>(
  (ref, id) async =>
      _value(await ref.read(travelDiaryRepositoryProvider).getMemory(id)),
);

/// What saving the form gives back: the memory, or field errors (contract
/// field names > codes), or a screen-level error code.
typedef SaveOutcome = ({
  Memory? memory,
  Map<String, String> fieldErrors,
  String? code,
});

/// Create, update and delete; each refreshes the lists that show it.
class DiaryActions {
  DiaryActions(this._ref);

  final Ref _ref;

  void _refresh([String? id]) {
    _ref
      ..invalidate(diaryProvider)
      ..invalidate(diarySummaryProvider);
    if (id != null) _ref.invalidate(memoryProvider(id));
  }

  Future<SaveOutcome> save(MemoryDraft draft, {String? id}) async {
    final repo = _ref.read(travelDiaryRepositoryProvider);
    final result = id == null
        ? await repo.create(draft)
        : await repo.update(id, draft);
    switch (result) {
      case Success(:final value):
        _refresh(id);
        return (
          memory: value,
          fieldErrors: const <String, String>{},
          code: null,
        );
      case Error(:final failure):
        if (failure.code == ErrorCodes.validation &&
            failure.fieldErrors.isNotEmpty) {
          return (memory: null, fieldErrors: failure.fieldErrors, code: null);
        }
        return (
          memory: null,
          fieldErrors: const <String, String>{},
          code: failure.code,
        );
    }
  }

  /// Returns an error code, or null when deleted.
  Future<String?> delete(String id) async {
    final result = await _ref.read(travelDiaryRepositoryProvider).delete(id);
    switch (result) {
      case Success():
        _refresh();
        return null;
      case Error(:final failure):
        return failure.code;
    }
  }
}

final diaryActionsProvider = Provider<DiaryActions>(DiaryActions.new);
