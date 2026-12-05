import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// "18 May 2026" in the app's language (local time).
String formatDay(BuildContext context, DateTime date) => DateFormat(
  'd MMM y',
  Localizations.localeOf(context).toLanguageTag(),
).format(date.toLocal());
