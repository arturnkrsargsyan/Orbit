import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/people/person_form_holder/person_form_holder_cubit.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/score_picker.dart';
import 'package:orbit/presentation/people/utils/person_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// Closeness now (always set, 5 to start) and the closeness you'd like
/// (optional), on the accent scale, with a line on the gap (D028).
class ClosenessFields extends StatelessWidget {
  const ClosenessFields({super.key});

  @override
  Widget build(BuildContext context) {
    final form = context.read<PersonFormHolderCubit>();
    final closeness = context.select<PersonFormHolderCubit, Score>(
      (cubit) => cubit.state.closeness,
    );
    final desired = context.select<PersonFormHolderCubit, Score?>(
      (cubit) => cubit.state.desiredCloseness,
    );
    final gap = PersonLabels.closenessGap(closeness, desired);
    final labelStyle = context.text.labelLarge?.copyWith(
      color: context.colors.textSecondary,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('How close are you now?', style: labelStyle),
        const SizedBox(height: OrbitSpacing.xs),
        ScorePicker(
          selected: closeness,
          palette: ScorePalette.accent,
          name: 'Closeness',
          lowLabel: 'Distant',
          highLabel: 'Very close',
          onPicked: form.setCloseness,
        ),
        const SizedBox(height: OrbitSpacing.lg),
        Row(
          children: [
            Expanded(
              child: Text(
                'How close would you like to be? (optional)',
                style: labelStyle,
              ),
            ),
            if (desired != null)
              TextButton(
                onPressed: () => form.setDesiredCloseness(null),
                child: const Text('Clear'),
              ),
          ],
        ),
        ScorePicker(
          selected: desired,
          palette: ScorePalette.accent,
          name: 'Desired closeness',
          lowLabel: 'Distant',
          highLabel: 'Very close',
          onPicked: form.setDesiredCloseness,
        ),
        if (gap != null)
          Padding(
            padding: const EdgeInsets.only(left: OrbitSpacing.xs),
            child: Text(
              gap,
              style: context.text.labelMedium?.copyWith(
                color: context.colors.accent,
              ),
            ),
          ),
      ],
    );
  }
}
