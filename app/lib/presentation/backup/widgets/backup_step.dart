import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// One step of importing a backup: an optional icon, a title, what to know,
/// and the buttons to go on.
class BackupStep extends StatelessWidget {
  const BackupStep({
    required this.title,
    required this.children,
    this.icon,
    this.iconColor,
    this.actions = const [],
    super.key,
  });

  final String title;
  final IconData? icon;
  final Color? iconColor;
  final List<Widget> children;

  /// Stacked full width, the main one first.
  final List<Widget> actions;

  static const double _iconSize = 40;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (icon case final icon?) ...[
          Icon(
            icon,
            size: _iconSize,
            color: iconColor ?? context.colors.accent,
          ),
          const SizedBox(height: OrbitSpacing.md),
        ],
        Text(title, style: context.text.titleLarge),
        const SizedBox(height: OrbitSpacing.sm),
        ...children,
        if (actions.isNotEmpty) const SizedBox(height: OrbitSpacing.lg),
        for (final (index, action) in actions.indexed) ...[
          if (index > 0) const SizedBox(height: OrbitSpacing.sm),
          action,
        ],
      ],
    );
  }
}
