import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/today/day_watcher/day_watcher_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/layout/readable_width.dart';
import 'package:orbit/presentation/plans/widgets/coming_up_section.dart';
import 'package:orbit/presentation/today/widgets/backup_reminder_card.dart';
import 'package:orbit/presentation/today/widgets/day_message.dart';
import 'package:orbit/presentation/today/widgets/day_strip.dart';
import 'package:orbit/presentation/today/widgets/quick_mood_logger.dart';
import 'package:orbit/presentation/today/widgets/timeline/day_timeline.dart';
import 'package:orbit_core/orbit_core.dart';

/// Everything below Today's header for one day: "Back to today" on other
/// days, the quick logger, then the strip and timeline of moods and
/// interactions (or a message when there is nothing to show).
///
/// Stateless: the screen owns the state and swaps in a new page, keyed by
/// day, when the day changes, so the page can slide in.
class DayPage extends StatelessWidget {
  const DayPage({
    required this.state,
    required this.rowKeys,
    required this.highlightedId,
    required this.onPickedPastDay,
    required this.onTapMood,
    required this.onTapInteraction,
    required this.onBackToToday,
    required this.onRetry,
    super.key,
  });

  final DayWatcherState state;

  /// Owned by the screen so it can scroll to a just-saved entry. One key per
  /// entry id, reused across rebuilds.
  final Map<String, GlobalKey> rowKeys;

  /// The entry that just got saved; its row glows briefly.
  final String? highlightedId;
  final ValueChanged<Score> onPickedPastDay;
  final ValueChanged<MoodEntry> onTapMood;
  final ValueChanged<Interaction> onTapInteraction;
  final VoidCallback onBackToToday;
  final VoidCallback onRetry;

  /// Keeps the space while a day loads (usually a few milliseconds), so the
  /// page doesn't jump when the day arrives. No spinner: it would only
  /// flash.
  static const double _loadingHeight = 120;

  @override
  Widget build(BuildContext context) {
    final moods = state.moods;
    final entries = state.entries;
    final Widget content = switch (state.status) {
      DayStatus.inProgress => const SizedBox(
        key: ValueKey('loading'),
        height: _loadingHeight,
      ),
      DayStatus.failure => DayMessage(
        key: const ValueKey('failure'),
        kind: DayMessageKind.failure,
        onRetry: onRetry,
      ),
      DayStatus.success when state.isEmpty => DayMessage(
        key: const ValueKey('empty'),
        kind: !state.hasAnyMood
            ? DayMessageKind.welcome
            : state.isToday
            ? DayMessageKind.emptyToday
            : DayMessageKind.emptyPastDay,
      ),
      DayStatus.success => Column(
        key: const ValueKey('day'),
        children: [
          // The strip shows how moods moved; without any it has nothing to
          // draw, and the timeline says enough.
          if (moods.isNotEmpty) ...[
            DayStrip(
              moods: moods,
              isToday: state.isToday,
              interactionTimes: [
                for (final interaction in state.interactions)
                  interaction.moment,
              ],
            ),
            const SizedBox(height: OrbitSpacing.md),
          ],
          DayTimeline(
            entries: entries,
            currentOffset: Locator.clock.currentUtcOffset(),
            highlightedId: highlightedId,
            rowKeys: {
              for (final entry in entries)
                entry.id: rowKeys.putIfAbsent(entry.id, GlobalKey.new),
            },
            onTapMood: onTapMood,
            onTapInteraction: onTapInteraction,
          ),
        ],
      ),
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        OrbitSpacing.screen,
        OrbitSpacing.xs,
        OrbitSpacing.screen,
        OrbitSpacing.fabClearance,
      ).readable(context),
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
        QuickMoodLogger(
          isToday: state.isToday,
          onPickedPastDay: onPickedPastDay,
          onAddDetails: onTapMood,
        ),
        const SizedBox(height: OrbitSpacing.lg),
        // Nothing to lose yet without a single mood.
        if (state.isToday && state.hasAnyMood) const BackupReminderCard(),
        // What's ahead belongs to today; past days are about that day.
        if (state.isToday) ComingUpSection(today: state.today),
        // Cross-fades loading → moods / message instead of popping in.
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: content,
        ),
      ],
    );
  }
}
