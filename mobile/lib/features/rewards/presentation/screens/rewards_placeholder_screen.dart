import 'package:material_ui/material_ui.dart';

import '../widgets/rewards_widgets.dart';

class RewardsPlaceholderScreen extends StatelessWidget {
  const RewardsPlaceholderScreen({super.key, required this.label, this.teamId});

  final String label;
  final String? teamId;

  @override
  Widget build(BuildContext context) =>
      const Scaffold(appBar: RewardsTopBar(), body: SizedBox.expand());
}
