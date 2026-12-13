import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/insights/insights_watcher/insights_watcher_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/empty_state.dart';
import 'package:orbit/presentation/core/ui/widgets/orbit_page_header.dart';
import 'package:orbit/presentation/core/ui/widgets/sliding_segments.dart';
import 'package:orbit/presentation/insights/habits/habits_tab.dart';
import 'package:orbit/presentation/insights/mood/mood_tab.dart';
import 'package:orbit/presentation/insights/overview/overview_tab.dart';
import 'package:orbit/presentation/insights/people/people_tab.dart';

/// The four Insights tabs, each answering one question: how's my week,
/// how am I, who, what do I keep doing (Stage 09 answers).
enum InsightsTab {
  overview('Overview'),
  mood('Mood'),
  people('People'),
  habits('Habits');

  const InsightsTab(this.label);

  final String label;
}

/// What your logging adds up to: patterns in your mood, the people around
/// you, your habits. Every insight says what it's based on, and appears
/// only once there's enough behind it (vault: Insights).
@RoutePage()
class InsightsScreen extends StatefulWidget implements AutoRouteWrapper {
  const InsightsScreen({super.key});

  @override
  Widget wrappedRoute(BuildContext context) => BlocProvider(
    create: (_) => Locator.insightsWatcherCubit..start(),
    child: this,
  );

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

/// Stateful for the open tab, which belongs to this visit.
class _InsightsScreenState extends State<InsightsScreen> {
  InsightsTab _tab = InsightsTab.overview;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<InsightsWatcherCubit>().state;
    return Scaffold(
      appBar: const OrbitPageHeader(title: 'Insights'),
      body: switch (state.status) {
        InsightsStatus.inProgress => const SizedBox.shrink(),
        InsightsStatus.failure => const EmptyState(
          icon: Icons.error_outline,
          title: 'Couldn’t load insights',
          message: 'Something went wrong while reading your data.',
        ),
        InsightsStatus.success => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                OrbitSpacing.screen,
                OrbitSpacing.xs,
                OrbitSpacing.screen,
                0,
              ),
              child: SlidingSegments<InsightsTab>(
                segments: [
                  for (final tab in InsightsTab.values)
                    SlidingSegment(value: tab, label: tab.label),
                ],
                selected: _tab,
                onChanged: (tab) => setState(() => _tab = tab),
              ),
            ),
            Expanded(child: _tabBody(state)),
          ],
        ),
      },
    );
  }

  Widget _tabBody(InsightsWatcherState state) {
    final report = state.report!;
    final people = state.data!.people;
    return switch (_tab) {
      InsightsTab.overview => OverviewTab(report: report, people: people),
      InsightsTab.mood => MoodTab(report: report),
      InsightsTab.people => PeopleTab(
        report: report,
        people: people,
        neverLoggedMinCloseness: state.neverLoggedMinCloseness,
      ),
      InsightsTab.habits => HabitsTab(report: report),
    };
  }
}
