import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// One line that opens a page: icon, name, current value, arrow. No
/// explanations here; they live on the page it opens (vault: D056).
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    required this.title,
    required this.onTap,
    this.icon,
    this.value,
    this.needsAttention = false,
    super.key,
  });

  final IconData? icon;
  final String title;

  /// How it's set now; null while loading, or where there's nothing to say.
  final String? value;

  /// Something doesn't work until you look at it: [value] says what.
  final bool needsAttention;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: icon == null ? null : Icon(icon),
    // On one line while both fit; with large text the value moves under the
    // name instead of squeezing it.
    title: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: OrbitSpacing.md,
      children: [
        Text(title),
        if (value case final value?)
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodyMedium?.copyWith(
              color: needsAttention
                  ? Theme.of(context).colorScheme.error
                  : context.colors.textSecondary,
            ),
          ),
      ],
    ),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );
}
