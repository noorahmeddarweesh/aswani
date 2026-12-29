import 'package:material_ui/material_ui.dart';

import '../widgets/team_widgets.dart';

/// Team detail, invitation, quest and achievement content is implemented in
/// follow-up feature work. Keep their routes real and their chrome consistent.
class TeamPlaceholderScreen extends StatelessWidget {
  const TeamPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const Scaffold(appBar: TeamTopBar(), body: SizedBox.expand());
}
