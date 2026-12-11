import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/orbit_colors.dart';

extension ContextX on BuildContext {
  /// Orbit's colours, including the mood scale.
  OrbitColors get colors => Theme.of(this).extension<OrbitColors>()!;

  TextTheme get text => Theme.of(this).textTheme;
}
