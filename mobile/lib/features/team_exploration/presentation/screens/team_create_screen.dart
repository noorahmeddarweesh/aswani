import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/result/result.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/eyebrow.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../domain/entities/team.dart';
import '../../team_routes.dart';
import '../viewmodels/team_view_models.dart';
import '../widgets/team_widgets.dart';
import '../../../../shared/widgets/motion.dart';
import '../../../../core/theme/app_motion.dart';

class TeamCreateScreen extends ConsumerStatefulWidget {
  const TeamCreateScreen({super.key});

  @override
  ConsumerState<TeamCreateScreen> createState() => _TeamCreateScreenState();
}

class _TeamCreateScreenState extends ConsumerState<TeamCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  TeamIcon _icon = TeamIcon.compass;
  TeamVisibility _visibility = TeamVisibility.private;
  String? _errorCode;

  bool get _validName =>
      _name.text.trim().length >= 2 && _name.text.trim().length <= 40;

  @override
  void initState() {
    super.initState();
    _name.addListener(_nameChanged);
  }

  void _nameChanged() => setState(() {});

  @override
  void dispose() {
    _name.removeListener(_nameChanged);
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _errorCode = null);
    final result = await ref
        .read(teamCreateViewModelProvider.notifier)
        .create(
          name: _name.text.trim(),
          description: _description.text.trim().isEmpty
              ? null
              : _description.text.trim(),
          icon: _icon,
          visibility: _visibility,
        );
    if (!mounted) return;
    switch (result) {
      case Success(:final value):
        context.pushReplacement(TeamRoutes.detail(value.id));
      case Error(:final failure):
        setState(() => _errorCode = failure.code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final createState = ref.watch(teamCreateViewModelProvider);
    return Scaffold(
      appBar: const TeamTopBar(),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            AppSpacing.lg,
            AppSpacing.screen,
            AppSpacing.xxl,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: staggered([
                    Eyebrow(l10n.teamEyebrow, color: context.palette.link),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      l10n.teamCreateHeadline,
                      style: context.text.headlineMedium?.copyWith(
                        color: context.palette.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (final icon in TeamIcon.values)
                          _IconChoice(
                            icon: icon,
                            selected: _icon == icon,
                            onTap: () => setState(() => _icon = icon),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    AppTextField(
                      fieldKey: const Key('team.name'),
                      label: l10n.teamName,
                      hint: l10n.teamNameHint,
                      controller: _name,
                      textInputAction: TextInputAction.next,
                      validator: (value) =>
                          (value?.trim().length ?? 0) >= 2 &&
                              (value?.trim().length ?? 0) <= 40
                          ? null
                          : l10n.teamNameInvalid,
                      onSubmitted: (_) => FocusScope.of(context).nextFocus(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      l10n.teamDescription,
                      style: context.text.labelLarge?.copyWith(
                        color: context.palette.ink,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    TextFormField(
                      key: const Key('team.description'),
                      controller: _description,
                      maxLines: 4,
                      minLines: 3,
                      maxLength: 140,
                      inputFormatters: [LengthLimitingTextInputFormatter(140)],
                      textInputAction: TextInputAction.newline,
                      decoration: InputDecoration(
                        hintText: l10n.teamDescriptionHint,
                        counterText: '',
                        filled: true,
                        fillColor: context.palette.inputFill,
                        border: const OutlineInputBorder(
                          borderRadius: BorderRadius.all(
                            Radius.circular(AppRadii.lg),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      l10n.teamVisibility,
                      style: context.text.titleMedium?.copyWith(
                        color: context.palette.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _VisibilityPicker(
                      value: _visibility,
                      onChanged: (value) => setState(() {
                        _visibility = value;
                      }),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: context.palette.selectedTint,
                        borderRadius: AppRadii.lgAll,
                        border: BorderDirectional(
                          start: BorderSide(
                            color: context.palette.accentGold,
                            width: 3,
                          ),
                        ),
                      ),
                      child: Text(
                        l10n.teamPrivateNotice,
                        style: context.text.bodyMedium?.copyWith(
                          color: context.palette.textSecondary,
                        ),
                      ),
                    ),
                    if (_errorCode != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        l10n.errorFor(_errorCode!),
                        style: context.text.bodyMedium?.copyWith(
                          color: context.colors.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    PrimaryButton(
                      label: l10n.teamCreateAction,
                      loading: createState.isLoading,
                      onPressed: _validName && !createState.isLoading
                          ? _submit
                          : null,
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IconChoice extends StatelessWidget {
  const _IconChoice({
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final TeamIcon icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    label: teamIconLabel(context, icon),
    selected: selected,
    button: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: AppRadii.xlAll,
      child: AnimatedContainer(
        duration: AppMotion.short,
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: selected
              ? context.palette.selectedTint
              : context.palette.surfaceMuted,
          borderRadius: AppRadii.xlAll,
          border: Border.all(
            color: selected ? context.palette.accentGold : Colors.transparent,
            width: 2,
          ),
        ),
        child: Icon(teamIconData(icon), color: context.palette.ink, size: 24),
      ),
    ),
  );
}

class _VisibilityPicker extends StatelessWidget {
  const _VisibilityPicker({required this.value, required this.onChanged});

  final TeamVisibility value;
  final ValueChanged<TeamVisibility> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xxs),
      decoration: BoxDecoration(
        color: context.palette.surfaceMuted,
        borderRadius: AppRadii.lgAll,
      ),
      child: Row(
        children: [
          for (final visibility in TeamVisibility.values)
            Expanded(
              child: Semantics(
                selected: visibility == value,
                button: true,
                child: InkWell(
                  borderRadius: AppRadii.mdAll,
                  onTap: () => onChanged(visibility),
                  child: AnimatedContainer(
                    duration: AppMotion.short,
                    constraints: const BoxConstraints(minHeight: 48),
                    decoration: BoxDecoration(
                      color: visibility == value
                          ? context.colors.surface
                          : Colors.transparent,
                      borderRadius: AppRadii.mdAll,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          visibility == TeamVisibility.private
                              ? LucideIcons.lockKeyhole
                              : LucideIcons.users,
                          size: 18,
                          color: context.palette.ink,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          visibility == TeamVisibility.private
                              ? l10n.teamPrivate
                              : l10n.teamPublic,
                          style: context.text.labelLarge?.copyWith(
                            color: context.palette.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
