import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/network/upload.dart';
import '../../../../core/responsive/window_size.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/utils/dates.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../../shared/widgets/confirm_sheet.dart';
import '../../../../shared/widgets/labeled_field.dart';
import '../../../../shared/widgets/photo_picker_field.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/memory.dart';
import '../../travel_diary_routes.dart';
import '../viewmodels/travel_diary_view_models.dart';
import '../widgets/memory_widgets.dart';

/// New memory, or Edit memory when [memoryId] is set.
class MemoryFormScreen extends ConsumerWidget {
  const MemoryFormScreen({super.key, this.memoryId});

  final String? memoryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final id = memoryId;
    if (id == null) return const _Form();
    return switch (ref.watch(memoryProvider(id))) {
      AsyncData(:final value) => _Form(memory: value),
      AsyncError(:final error) => Scaffold(
        appBar: AppTopBar(title: l10n.memoryEditTitle),
        body: ErrorState(
          message: l10n.errorFor(
            error is Failure ? error.code : ErrorCodes.unknown,
          ),
          onRetry: () => ref.invalidate(memoryProvider(id)),
        ),
      ),
      _ => Scaffold(
        appBar: AppTopBar(title: l10n.memoryEditTitle),
        body: const Padding(
          padding: AppSpacing.screenPadding,
          child: Column(
            children: [
              SkeletonBox(height: 200),
              SizedBox(height: AppSpacing.lg),
              SkeletonBox(height: 56),
              SizedBox(height: AppSpacing.lg),
              SkeletonBox(height: 120),
            ],
          ),
        ),
      ),
    };
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form({this.memory});

  final Memory? memory;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  late final _title = TextEditingController(text: widget.memory?.title);
  late final _story = TextEditingController(text: widget.memory?.story);
  late final _place = TextEditingController(text: widget.memory?.placeName);
  final _placeFocus = FocusNode();
  late DateTime? _date = widget.memory?.visitedOn;
  late final Set<MemoryTag> _tags = {...?widget.memory?.tags};
  late final List<String> _kept = [...?widget.memory?.photos];
  List<UploadFile> _photos = const [];

  Map<String, String> _errors = const {};
  bool _saving = false;
  bool _dirty = false;
  bool _done = false;

  bool get _editing => widget.memory != null;

  @override
  void initState() {
    super.initState();
    for (final c in [_title, _story, _place]) {
      c.addListener(_changed);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _story.dispose();
    _place.dispose();
    _placeFocus.dispose();
    super.dispose();
  }

  void _changed() {
    if (!_dirty) setState(() => _dirty = true);
  }

  MemoryDraft get _draft => MemoryDraft(
    title: _title.text,
    story: _story.text,
    placeName: _place.text,
    visitedOn: _date,
    tags: _tags,
    newPhotos: _photos,
    keepPhotos: _kept,
  );

  String? _message(String field) {
    final l10n = context.l10n;
    final code = _errors[field];
    if (code == null) return null;
    final (min, max) = switch (field) {
      'title' => (MemoryRules.titleMin, MemoryRules.titleMax),
      'place_name' => (MemoryRules.placeMin, MemoryRules.placeMax),
      'story' => (0, MemoryRules.storyMax),
      _ => (0, MemoryRules.maxPhotos),
    };
    return switch (code) {
      'REQUIRED' => l10n.memoryErrRequired,
      'TOO_SHORT' => l10n.memoryErrTooShort(min),
      'TOO_LONG' => l10n.memoryErrTooLong(max),
      'IN_FUTURE' => l10n.memoryErrFuture,
      'TOO_EARLY' => l10n.memoryErrTooEarly,
      'TOO_MANY_PHOTOS' => l10n.memoryErrTooManyPhotos(MemoryRules.maxPhotos),
      'FILE_TOO_LARGE' || 'UNSUPPORTED_FILE_TYPE' => l10n.errorFor(code),
      _ => l10n.memoryErrInvalid,
    };
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? today,
      firstDate: MemoryRules.earliest,
      lastDate: today,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = picked;
      _dirty = true;
      _errors = {..._errors}..remove('visited_on');
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    final errors = MemoryRules.check(_draft, today: DateTime.now());
    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      return;
    }
    setState(() {
      _saving = true;
      _errors = const {};
    });
    final outcome = await ref
        .read(diaryActionsProvider)
        .save(_draft, id: widget.memory?.id);
    if (!mounted) return;
    setState(() => _saving = false);
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    if (outcome.memory case final saved?) {
      _done = true;
      messenger.showSnackBar(SnackBar(content: Text(l10n.memorySaved)));
      if (_editing) {
        context.pop();
      } else {
        context.pushReplacement(TravelDiaryRoutes.memory(saved.id));
      }
      return;
    }
    if (outcome.fieldErrors.isNotEmpty) {
      setState(
        () => _errors = {
          for (final MapEntry(:key, :value) in outcome.fieldErrors.entries)
            key == 'keep_photos' ? 'photos' : key: value,
        },
      );
      return;
    }
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.errorFor(outcome.code ?? 'UNKNOWN'))),
    );
  }

  Future<void> _leave() async {
    final l10n = context.l10n;
    final ok = await showConfirmSheet(
      context,
      title: l10n.memoryDiscardTitle,
      message: l10n.memoryDiscardBody,
      confirmLabel: l10n.memoryDiscard,
      destructive: true,
    );
    if (ok && mounted) {
      _done = true;
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final lang = Localizations.localeOf(context).languageCode;
    final room = MemoryRules.maxPhotos - _kept.length;

    return PopScope(
      canPop: !_dirty || _done,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppTopBar(
          title: _editing ? l10n.memoryEditTitle : l10n.memoryNew,
          // maybePop goes through PopScope, so unsaved changes ask first
          // (a plain pop would skip the question).
          onBack: () => Navigator.of(context).maybePop(),
        ),
        body: SafeArea(
          top: false,
          child: MaxWidthBox(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.xs,
                AppSpacing.screen,
                AppSpacing.xxl,
              ),
              children: [
                if (_kept.isNotEmpty) ...[
                  KeptMemoryPhotos(
                    photos: _kept,
                    onRemove: (p) => setState(() {
                      _kept.remove(p);
                      _dirty = true;
                      _errors = {..._errors}..remove('photos');
                    }),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                if (room > 0)
                  PhotoPickerField(
                    title: l10n.memoryPhotosTitle,
                    subtitle: l10n.memoryPhotosHint(MemoryRules.maxPhotos),
                    buttonLabel: l10n.memoryChoosePhotos,
                    max: room,
                    photos: _photos,
                    errorText: _message('photos'),
                    onChanged: (photos) => setState(() {
                      _photos = photos;
                      _dirty = true;
                      _errors = {..._errors}..remove('photos');
                    }),
                  ),
                const SizedBox(height: AppSpacing.lg),
                LabeledField(
                  label: l10n.memoryTitleLabel,
                  child: TextField(
                    controller: _title,
                    maxLength: MemoryRules.titleMax,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      hintText: l10n.memoryTitleHint,
                      errorText: _message('title'),
                      counterText: '',
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                LabeledField(
                  label: l10n.memoryStoryLabel,
                  child: TextField(
                    controller: _story,
                    minLines: 4,
                    maxLines: 10,
                    maxLength: MemoryRules.storyMax,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: l10n.memoryStoryHint,
                      errorText: _message('story'),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                LabeledField(
                  label: l10n.memoryPlaceLabel,
                  child: RawAutocomplete<String>(
                    textEditingController: _place,
                    focusNode: _placeFocus,
                    optionsBuilder: (value) {
                      final q = value.text.trim().toLowerCase();
                      if (q.isEmpty) return const [];
                      return [
                        for (final (en, ar) in kAswanPlaces)
                          if (en.toLowerCase().contains(q) || ar.contains(q))
                            lang == 'ar' ? ar : en,
                      ];
                    },
                    fieldViewBuilder: (context, controller, focus, submit) =>
                        TextField(
                          controller: controller,
                          focusNode: focus,
                          maxLength: MemoryRules.placeMax,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => submit(),
                          decoration: InputDecoration(
                            hintText: l10n.memoryPlaceHint,
                            errorText: _message('place_name'),
                            counterText: '',
                            prefixIcon: const Icon(LucideIcons.mapPin),
                          ),
                        ),
                    optionsViewBuilder: (context, onSelected, options) => Align(
                      alignment: AlignmentDirectional.topStart,
                      child: Material(
                        elevation: 4,
                        borderRadius: AppRadii.lgAll,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxHeight: 240,
                            maxWidth: 360,
                          ),
                          child: ListView(
                            padding: EdgeInsets.zero,
                            shrinkWrap: true,
                            children: [
                              for (final o in options)
                                ListTile(
                                  leading: const Icon(LucideIcons.mapPin),
                                  title: Text(o),
                                  onTap: () => onSelected(o),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                LabeledField(
                  label: l10n.memoryDateLabel,
                  child: Semantics(
                    button: true,
                    label: l10n.memoryDateLabel,
                    value: _date == null ? null : formatDay(context, _date!),
                    child: InkWell(
                      borderRadius: AppRadii.lgAll,
                      onTap: _pickDate,
                      child: InputDecorator(
                        decoration: InputDecoration(
                          errorText: _message('visited_on'),
                          prefixIcon: const Icon(LucideIcons.calendar),
                        ),
                        child: Text(
                          _date == null
                              ? l10n.memoryDateHint
                              : formatDay(context, _date!),
                          style: context.text.bodyLarge?.copyWith(
                            color: _date == null
                                ? palette.textTertiary
                                : palette.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                LabeledField(
                  label: l10n.memoryTagsLabel,
                  child: Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final t in MemoryTag.values)
                        FilterChip(
                          label: Text(memoryTagLabel(l10n, t)),
                          selected: _tags.contains(t),
                          onSelected: (on) => setState(() {
                            on ? _tags.add(t) : _tags.remove(t);
                            _dirty = true;
                          }),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                PrimaryButton(
                  label: _editing ? l10n.memorySaveChanges : l10n.memorySave,
                  loading: _saving,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
