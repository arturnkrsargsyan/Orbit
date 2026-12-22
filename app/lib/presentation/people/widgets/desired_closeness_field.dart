import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/people/person_form_holder/person_form_holder_cubit.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/score_picker.dart';
import 'package:orbit/presentation/people/utils/person_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// The closeness you'd like (optional), with a line on the gap to how it
/// is now (D028).
class DesiredClosenessField extends StatelessWidget {
  const DesiredClosenessField({super.key});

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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'How close would you like to be?',
                style: context.text.labelLarge?.copyWith(
                  color: context.colors.textSecondary,
                ),
              ),
            ),
            if (desired != null)
              TextButton(
                onPressed: () => form.setDesiredCloseness(null),
                child: const Text('Clear'),
              ),
          ],
        ),
        const SizedBox(height: OrbitSpacing.xs),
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
