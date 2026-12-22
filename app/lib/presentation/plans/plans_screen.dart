import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/plans/coming_up.dart';
import 'package:orbit/application/plans/open_plans_watcher/open_plans_watcher_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/layout/readable_width.dart';
import 'package:orbit/presentation/people/widgets/people_list_message.dart';
import 'package:orbit/presentation/plans/widgets/coming_up_item_tile.dart';
import 'package:orbit/presentation/plans/widgets/plan_actions.dart';
import 'package:orbit/presentation/plans/widgets/plan_sheet.dart';
import 'package:orbit/presentation/plans/widgets/plan_tile.dart';
import 'package:orbit_core/orbit_core.dart';

/// Every open plan, from Today's "See all": still open, coming up (with
/// birthdays), and later (Stage 07 answers). Ended plans live on each
/// person's page.
@RoutePage()
class PlansScreen extends StatelessWidget implements AutoRouteWrapper {
  const PlansScreen({super.key});

  @override
  Widget wrappedRoute(BuildContext context) => BlocProvider(
    create: (_) => Locator.openPlansWatcherCubit..start(),
    child: this,
  );

  @override
  Widget build(BuildContext context) {
    final state = context.watch<OpenPlansWatcherCubit>().state;
    final today = LocalMoment.now(Locator.clock).date;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Plans'),
        actions: [
          IconButton(
            tooltip: 'New plan',
            icon: const Icon(Icons.add),
            onPressed: () => showPlanSheet(context),
          ),
        ],
      ),
      body: switch (state.status) {
        OpenPlansStatus.inProgress => const SizedBox.shrink(),
        OpenPlansStatus.failure => const PeopleListMessage(
          icon: Icons.error_outline,
          title: 'Couldn’t load plans',
          message: 'Please try again in a moment.',
        ),
        OpenPlansStatus.success => _PlansList(
          comingUp: state.comingUp(today),
          people: state.people,
          today: today,
        ),
      },
    );
  }
}

class _PlansList extends StatelessWidget {
  const _PlansList({
    required this.comingUp,
    required this.people,
    required this.today,
  });

  final ComingUp comingUp;
  final Map<String, Person> people;
  final LocalDate today;

  @override
  Widget build(BuildContext context) {
    if (comingUp.isEmpty && comingUp.later.isEmpty) {
      return PeopleListMessage(
        icon: Icons.event_outlined,
        title: 'No plans yet',
        message:
            'Dinner next month, a call on Sunday, a trip someday: '
            'plans keep the good intentions in sight.',
        actionLabel: 'New plan',
        onAction: () => showPlanSheet(context),
      );
    }

    Widget plan(Plan plan) => PlanTile(
      plan: plan,
      people: people,
      today: today,
      onTap: () => openPlanActions(context, plan),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        OrbitSpacing.screen,
        0,
        OrbitSpacing.screen,
        OrbitSpacing.xxxl,
      ).readable(context),
      children: [
        if (comingUp.stillOpen.isNotEmpty) ...[
          const _Heading('Still open'),
          for (final p in comingUp.stillOpen) plan(p),
        ],
        if (comingUp.soon.isNotEmpty) ...[
          const _Heading('Coming up'),
          for (final item in comingUp.soon)
            ComingUpItemTile(item: item, people: people, today: today),
        ],
        if (comingUp.later.isNotEmpty) ...[
          const _Heading('Later'),
          for (final p in comingUp.later) plan(p),
        ],
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: OrbitSpacing.lg),
    child: Text(
      text,
      style: context.text.titleMedium?.copyWith(
        color: context.colors.textSecondary,
      ),
    ),
  );
}
