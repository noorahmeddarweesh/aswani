import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../extensions/context_x.dart';
import 'motion.dart';

/// One choice of an [AppSegmented].
class Segment<T> {
  const Segment(this.value, this.label);

  final T value;
  final String label;
}

/// Two or three choices on a light grey track; the chosen one is a white
/// pill that slides across, as in the prototype (Daily / Weekly, GPS / code,
/// Collections / Achievements).
class AppSegmented<T> extends StatelessWidget {
  const AppSegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  final List<Segment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final index = segments.indexWhere((s) => s.value == selected);
    final n = segments.length;
    final x = n == 1 ? 0.0 : -1 + 2 * index / (n - 1);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xxs + 1),
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: AppRadii.xlAll,
      ),
      child: Stack(
        children: [
          if (index >= 0)
            Positioned.fill(
              child: AnimatedAlign(
                alignment: AlignmentDirectional(x, 0),
                duration: AppMotion.medium,
                curve: AppMotion.standard,
                child: FractionallySizedBox(
                  widthFactor: 1 / n,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: context.colors.surface,
                      borderRadius: AppRadii.lgAll,
                      boxShadow: [
                        BoxShadow(
                          color: context.colors.primary.withValues(alpha: 0.08),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Row(
            children: [
              for (final s in segments)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: s.value == selected,
                    child: InkWell(
                      borderRadius: AppRadii.lgAll,
                      onTap: () {
                        if (s.value == selected) return;
                        Haptics.selection();
                        onChanged(s.value);
                      },
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: AppSpacing.minTouchTarget,
                        ),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xs,
                              vertical: AppSpacing.xs,
                            ),
                            child: AnimatedDefaultTextStyle(
                              duration: AppMotion.short,
                              style: context.text.labelLarge!.copyWith(
                                color: s.value == selected
                                    ? palette.ink
                                    : palette.textSecondary,
                                fontWeight: s.value == selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                              child: Text(
                                s.label,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
