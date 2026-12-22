import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/orbit_sheet.dart';
import 'package:orbit/presentation/core/ui/widgets/score_picker.dart';
import 'package:orbit_core/orbit_core.dart';

/// Only the numbers, for a tapped reminder (vault: D052). Completes with
/// the picked one, or null if dismissed; saving it is up to the caller.
Future<Score?> showQuickMoodSheet(BuildContext context) =>
    OrbitSheet.show<Score>(
      context: context,
      builder: (_) => const QuickMoodSheet(),
    );

class QuickMoodSheet extends StatelessWidget {
  const QuickMoodSheet({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      OrbitSpacing.screen,
      0,
      OrbitSpacing.screen,
      OrbitSpacing.xl,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('How are you feeling?', style: context.text.titleLarge),
        const SizedBox(height: OrbitSpacing.sm),
        ScorePicker(onPicked: (score) => Navigator.of(context).pop(score)),
      ],
    ),
  );
}
