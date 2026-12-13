import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// "Early sign": shown, but on few records (vault: D014 Insight rules).
class EarlySignBadge extends StatelessWidget {
  const EarlySignBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceMuted,
        borderRadius: OrbitRadii.pillAll,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: OrbitSpacing.sm,
          vertical: OrbitSpacing.xxs,
        ),
        child: Text(
          'Early sign',
          style: context.text.labelSmall?.copyWith(color: colors.textSecondary),
        ),
      ),
    );
  }
}
