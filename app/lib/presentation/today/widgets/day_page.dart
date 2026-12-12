import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/moods/day_moods_watcher/day_moods_watcher_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/today/widgets/day_message.dart';
import 'package:orbit/presentation/today/widgets/day_strip.dart';
import 'package:orbit/presentation/today/widgets/mood_timeline.dart';
import 'package:orbit/presentation/today/widgets/quick_mood_logger.dart';
import 'package:orbit_core/orbit_core.dart';

/// Everything below Today's header for one day: "Back to today" on other
/// days, the quick logger, then the strip and timeline (or a message when
/// there is nothing to show).
///
/// Stateless: the screen owns the state and swaps in a new page, keyed by
/// day, when the day changes, so the page can slide in.
class DayPage extends StatelessWidget {
  const DayPage({
    required this.state,
    required this.rowKeys,
    required this.highlightedId,
    required this.onPicked,
    required this.onTapMood,
    required this.onBackToToday,
    required this.onRetry,
    super.key,
  });

  final DayMoodsWatcherState state;

  /// Owned by the screen so it can scroll to a just-saved mood. One key per
  /// mood id, reused across rebuilds.
  final Map<String, GlobalKey> rowKeys;

  /// The mood that just got saved; its row glows briefly.
  final String? highlightedId;
  final ValueChanged<Score> onPicked;
  final ValueChanged<MoodEntry> onTapMood;
  final VoidCallback onBackToToday;
  final VoidCallback onRetry;

  /// Keeps the space while a day loads (usually a few milliseconds), so the
  /// page doesn't jump when the moods arrive. No spinner: it would only
  /// flash.
  static const double _loadingHeight = 120;

  @override
  Widget build(BuildContext context) {
    final moods = state.moods;
    final Widget content = switch (state.status) {
      DayMoodsStatus.inProgress => const SizedBox(
        key: ValueKey('loading'),
        height: _loadingHeight,
      ),
      DayMoodsStatus.failure => DayMessage(
        key: const ValueKey('failure'),
        kind: DayMessageKind.failure,
        onRetry: onRetry,
      ),
      DayMoodsStatus.success when moods.isEmpty => DayMessage(
        key: const ValueKey('empty'),
        kind: !state.hasAnyMood
            ? DayMessageKind.welcome
            : state.isToday
            ? DayMessageKind.emptyToday
            : DayMessageKind.emptyPastDay,
      ),
      DayMoodsStatus.success => Column(
        key: const ValueKey('moods'),
        children: [
          DayStrip(moods: moods, isToday: state.isToday),
          const SizedBox(height: OrbitSpacing.md),
          MoodTimeline(
            moods: moods,
            currentOffset: Locator.clock.currentUtcOffset(),
            highlightedId: highlightedId,
            rowKeys: {
              for (final mood in moods)
                mood.id: rowKeys.putIfAbsent(mood.id, GlobalKey.new),
            },
            onTap: onTapMood,
          ),
        ],
      ),
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        OrbitSpacing.screen,
        OrbitSpacing.xs,
        OrbitSpacing.screen,
        OrbitSpacing.xxxl,
      ),
      children: [
        if (!state.isToday)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(bottom: OrbitSpacing.sm),
              child: TextButton.icon(
                onPressed: onBackToToday,
                icon: const Icon(Icons.today_outlined, size: 18),
                label: const Text('Back to today'),
              ),
            ),
          ),
        QuickMoodLogger(isToday: state.isToday, onPicked: onPicked),
        const SizedBox(height: OrbitSpacing.lg),
        // Cross-fades loading → moods / message instead of popping in.
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: content,
        ),
      ],
    );
  }
}
