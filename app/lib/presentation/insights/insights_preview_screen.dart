import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/insights/insights_watcher/insights_watcher_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/utils/insight_preview_lines.dart';

/// Debug only (Stage 08 answers): every insight as text, to check the
/// engine against real data before the Insights screens (Stage 09).
@RoutePage()
class InsightsPreviewScreen extends StatelessWidget
    implements AutoRouteWrapper {
  const InsightsPreviewScreen({super.key});

  @override
  Widget wrappedRoute(BuildContext context) => BlocProvider(
    create: (_) => Locator.insightsWatcherCubit..start(),
    child: this,
  );

  @override
  Widget build(BuildContext context) {
    final state = context.watch<InsightsWatcherCubit>().state;
    final report = state.report;
    final data = state.data;
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(title: const Text('Insights preview')),
      body: switch (state.status) {
        InsightsStatus.inProgress => const SizedBox.shrink(),
        InsightsStatus.failure => const Center(
          child: Text('Couldn’t load the data'),
        ),
        InsightsStatus.success => ListView(
          padding: const EdgeInsets.fromLTRB(
            OrbitSpacing.screen,
            0,
            OrbitSpacing.screen,
            OrbitSpacing.xxxl,
          ),
          children: [
            for (final section in InsightPreviewLines.of(
              report!,
              data!.people,
              neverLoggedMinCloseness: state.neverLoggedMinCloseness,
            )) ...[
              Padding(
                padding: const EdgeInsets.only(
                  top: OrbitSpacing.lg,
                  bottom: OrbitSpacing.xs,
                ),
                child: Text(section.title, style: context.text.titleSmall),
              ),
              if (section.lines.isEmpty)
                Text(
                  'Nothing yet',
                  style: context.text.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              for (final line in section.lines)
                Padding(
                  padding: const EdgeInsets.only(bottom: OrbitSpacing.xs),
                  child: SelectableText(line, style: context.text.bodySmall),
                ),
            ],
          ],
        ),
      },
    );
  }
}
