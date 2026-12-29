import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_top_bar.dart';

class RewardsTopBar extends StatelessWidget implements PreferredSizeWidget {
  const RewardsTopBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) => AppTopBar(
    title: context.l10n.rewardsStoreTitle,
    trailing: Padding(
      padding: const EdgeInsetsDirectional.only(end: AppSpacing.xs),
      child: Icon(LucideIcons.compass, color: context.palette.ink, size: 22),
    ),
  );
}
