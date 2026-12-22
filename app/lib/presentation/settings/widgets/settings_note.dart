import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// A sentence or two of explanation inside a settings card.
class SettingsNote extends StatelessWidget {
  const SettingsNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: OrbitSpacing.lg,
      vertical: OrbitSpacing.sm,
    ),
    child: Text(
      text,
      style: context.text.bodyMedium?.copyWith(
        color: context.colors.textSecondary,
      ),
    ),
  );
}
