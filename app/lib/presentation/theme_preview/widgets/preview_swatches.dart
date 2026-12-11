import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// The named colours of the current palette.
class PreviewSwatches extends StatelessWidget {
  const PreviewSwatches({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final swatches = {
      'Background': c.background,
      'Surface': c.surface,
      'Muted': c.surfaceMuted,
      'Border': c.border,
      'Text': c.textPrimary,
      'Text 2': c.textSecondary,
      'Accent': c.accent,
      'Accent soft': c.accentSoft,
    };
    return Wrap(
      spacing: OrbitSpacing.md,
      runSpacing: OrbitSpacing.md,
      children: [
        for (final MapEntry(key: name, value: color) in swatches.entries)
          SizedBox(
            width: 72,
            child: Column(
              children: [
                Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: OrbitRadii.mdAll,
                    border: Border.all(color: c.border),
                  ),
                ),
                const SizedBox(height: OrbitSpacing.xs),
                Text(
                  name,
                  style: context.text.labelSmall?.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
