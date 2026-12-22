import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/interactions/person_interactions_watcher/person_interactions_watcher_cubit.dart';
import 'package:orbit/application/people/person_watcher/person_watcher_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/layout/readable_width.dart';
import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit/presentation/interactions/open_interaction_form.dart';
import 'package:orbit/presentation/people/widgets/interaction_tile.dart';
import 'package:orbit_core/orbit_core.dart';

/// Every interaction with one person, newest first, under month headings
/// ("December 2026 · 4"). Behind "See all" on the profile (Stage 06
/// answers).
@RoutePage()
class PersonTimelineScreen extends StatelessWidget implements AutoRouteWrapper {
  const PersonTimelineScreen({
    @PathParam('personId') required this.personId,
    super.key,
  });

  final String personId;

  @override
  Widget wrappedRoute(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => Locator.personWatcherCubit..start(personId)),
      BlocProvider(
        create: (_) => Locator.personInteractionsWatcherCubit..start(personId),
      ),
    ],
    child: this,
  );

  @override
  Widget build(BuildContext context) {
    final name = context.select<PersonWatcherCubit, String?>(
      (cubit) => cubit.state.whenOrNull(success: (person) => person.name),
    );
    final state = context.watch<PersonInteractionsWatcherCubit>().state;
    final today = LocalMoment.now(Locator.clock).date;

    // Months newest first, each with its interactions (already newest
    // first).
    final months = <(int, int), List<Interaction>>{};
    for (final interaction in state.interactions) {
      final day = interaction.moment.date;
      (months[(day.year, day.month)] ??= []).add(interaction);
    }

    return Scaffold(
      appBar: AppBar(title: Text(name == null ? 'Interactions' : 'With $name')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          OrbitSpacing.screen,
          OrbitSpacing.sm,
          OrbitSpacing.screen,
          OrbitSpacing.xxxl,
        ).readable(context),
        children: [
          for (final MapEntry(key: (year, month), value: list)
              in months.entries) ...[
            Padding(
              padding: const EdgeInsets.only(
                top: OrbitSpacing.lg,
                bottom: OrbitSpacing.sm,
              ),
              child: Text(
                '${DateLabels.monthYear(year, month)} · ${list.length}',
                style: context.text.titleMedium?.copyWith(
                  color: context.colors.textSecondary,
                ),
              ),
            ),
            for (final interaction in list)
              InteractionTile(
                interaction: interaction,
                others: [
                  for (final id in interaction.participantIds)
                    if (id != personId) ?state.people[id]?.name,
                ],
                today: today,
                onTap: () =>
                    openInteractionForm(context, interaction: interaction),
              ),
          ],
        ],
      ),
    );
  }
}
