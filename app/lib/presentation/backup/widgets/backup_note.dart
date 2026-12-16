import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// A short note with an icon on a soft wash: what to know before going on.
class BackupNote extends StatelessWidget {
  const BackupNote({
    required this.icon,
    required this.text,
    this.isWarning = false,
    super.key,
  });

  final IconData icon;
  final String text;

  /// In the error colour, for what can't be undone.
  final bool isWarning;

  /// Light enough to read the text on, strong enough to stand apart.
  static const double _washOpacity = 0.12;

  @override
  Widget build(BuildContext context) {
    final tone = isWarning
        ? Theme.of(context).colorScheme.error
        : context.colors.accent;
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: _washOpacity),
        borderRadius: OrbitRadii.mdAll,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: tone),
          const SizedBox(width: OrbitSpacing.sm),
          Expanded(child: Text(text, style: context.text.bodyMedium)),
        ],
      ),
    );
  }
}
