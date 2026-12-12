import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/orbit_colors.dart';

extension ContextX on BuildContext {
  /// Orbit's colours, including the mood scale.
  OrbitColors get colors => Theme.of(this).extension<OrbitColors>()!;

  TextTheme get text => Theme.of(this).textTheme;

  /// [wall] as a time of day, in the device's 12- or 24-hour style.
  String formatTime(DateTime wall) =>
      MaterialLocalizations.of(this).formatTimeOfDay(
        TimeOfDay.fromDateTime(wall),
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(this),
      );
}
