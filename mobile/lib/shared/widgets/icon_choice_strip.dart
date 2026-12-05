import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_spacing.dart';
import '../extensions/context_x.dart';
import 'motion.dart';

/// One tile of an [IconChoiceStrip].
class IconChoice<T> {
  const IconChoice(this.value, this.icon, this.label);

  final T value;
  final IconData icon;
  final String label;
}

/// A row of square icon tiles that scrolls sideways; one is selected
/// (navy, gold icon). Used for the Passport collections and gem kinds.
class IconChoiceStrip<T> extends StatelessWidget {
  const IconChoiceStrip({
    super.key,
    required this.choices,
    required this.selected,
    required this.onSelected,
    this.outlined = true,
  });

  final List<IconChoice<T>> choices;
  final T? selected;
  final ValueChanged<T> onSelected;

  /// Outlined tiles (Passport) or filled muted tiles (Hidden Gems).
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: choices.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
        itemBuilder: (context, i) {
          final c = choices[i];
          final on = c.value == selected;
          final fg = on ? context.colors.onPrimary : palette.textSecondary;
          return Semantics(
            selected: on,
            button: true,
            child: Material(
              color: on
                  ? context.colors.primary
                  : outlined
                  ? context.colors.surface
                  : palette.surfaceMuted,
              shape: RoundedRectangleBorder(
                borderRadius: AppRadii.xlAll,
                side: on || !outlined
                    ? BorderSide.none
                    : BorderSide(color: palette.border),
              ),
              child: InkWell(
                borderRadius: AppRadii.xlAll,
                onTap: () {
                  Haptics.selection();
                  onSelected(c.value);
                },
                child: SizedBox(
                  width: 96,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          c.icon,
                          color: on ? palette.accentGold : palette.link,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          c.label,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.bodySmall?.copyWith(color: fg),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
