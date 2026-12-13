import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// A short message where the People list would be: nothing matches, or
/// loading failed. Smaller than the full empty state, since the search and
/// filters stay on screen above it.
class PeopleListMessage extends StatelessWidget {
  const PeopleListMessage({
    this.scrolls = true,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  /// False when it sits inside a list that already scrolls.
  final bool scrolls;

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final label = actionLabel;
    final children = [
      Icon(icon, size: 32, color: colors.textSecondary),
      const SizedBox(height: OrbitSpacing.md),
      Text(title, textAlign: TextAlign.center, style: context.text.titleMedium),
      const SizedBox(height: OrbitSpacing.xs),
      Text(
        message,
        textAlign: TextAlign.center,
        style: context.text.bodyMedium?.copyWith(color: colors.textSecondary),
      ),
      if (label != null) ...[
        const SizedBox(height: OrbitSpacing.lg),
        Center(
          child: TextButton(onPressed: onAction, child: Text(label)),
        ),
      ],
    ];
    const padding = EdgeInsets.all(OrbitSpacing.xxl);
    if (!scrolls) {
      return Padding(
        padding: padding,
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      );
    }
    // A list, so the message scrolls instead of overflowing when the
    // keyboard is up.
    return ListView(padding: padding, children: children);
  }
}
