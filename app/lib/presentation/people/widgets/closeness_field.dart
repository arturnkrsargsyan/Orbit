import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/people/person_form_holder/person_form_holder_cubit.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/score_picker.dart';
import 'package:orbit_core/orbit_core.dart';

/// Closeness now: always set, 5 to start, on the accent scale (D028).
class ClosenessField extends StatelessWidget {
  const ClosenessField({super.key});

  @override
  Widget build(BuildContext context) {
    final closeness = context.select<PersonFormHolderCubit, Score>(
      (cubit) => cubit.state.closeness,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'How close are you now?',
          style: context.text.labelLarge?.copyWith(
            color: context.colors.textSecondary,
          ),
        ),
        const SizedBox(height: OrbitSpacing.xs),
        ScorePicker(
          selected: closeness,
          palette: ScorePalette.accent,
          name: 'Closeness',
          lowLabel: 'Distant',
          highLabel: 'Very close',
          onPicked: context.read<PersonFormHolderCubit>().setCloseness,
        ),
      ],
    );
  }
}
