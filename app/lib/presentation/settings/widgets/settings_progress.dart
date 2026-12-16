import 'package:material_ui/material_ui.dart';

/// A small spinner at the end of a settings row while it works.
class SettingsProgress extends StatelessWidget {
  const SettingsProgress({super.key});

  static const double _size = 20;

  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: _size,
    child: CircularProgressIndicator(strokeWidth: 2),
  );
}
