import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/developer/sample_data_performer_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/settings/widgets/sample_data_sheet.dart';
import 'package:orbit/presentation/settings/widgets/settings_progress.dart';

/// Developer tool (vault: D018): replaces everything with made-up data.
class SampleDataTile extends StatelessWidget {
  const SampleDataTile({super.key});

  Future<void> _generate(BuildContext context) async {
    final cubit = context.read<SampleDataPerformerCubit>();
    final options = await showSampleDataSheet(context);
    if (options != null) await cubit.generate(options);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => Locator.sampleDataPerformerCubit,
      child: BlocConsumer<SampleDataPerformerCubit, SampleDataPerformerState>(
        listener: (context, state) {
          final message = state.whenOrNull(
            generated: (summary) => 'Sample data ready: $summary',
            failure: () => 'Couldn’t do that. Please try again.',
          );
          if (message == null) return;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(message)));
        },
        builder: (context, state) {
          final isBusy = state.maybeWhen(
            inProgress: () => true,
            orElse: () => false,
          );
          return ListTile(
            leading: const Icon(Icons.auto_awesome_outlined),
            title: const Text('Add sample data'),
            subtitle: const Text(
              'Replaces everything with made-up data you choose',
            ),
            trailing: isBusy ? const SettingsProgress() : null,
            onTap: isBusy ? null : () => unawaited(_generate(context)),
          );
        },
      ),
    );
  }
}
