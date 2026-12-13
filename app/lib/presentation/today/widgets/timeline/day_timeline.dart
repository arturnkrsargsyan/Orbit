import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/today/day_watcher/day_watcher_cubit.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/today/widgets/timeline/interaction_row.dart';
import 'package:orbit/presentation/today/widgets/timeline/mood_row.dart';
import 'package:orbit_core/orbit_core.dart';

/// The day's moods and interactions in time order, oldest first, on a thin
/// vertical line.
class DayTimeline extends StatelessWidget {
  const DayTimeline({
    required this.entries,
    required this.currentOffset,
    required this.onTapMood,
    required this.onTapInteraction,
    this.highlightedId,
    this.rowKeys = const {},
    super.key,
  });

  final List<DayEntry> entries;

  /// The device's offset now; entries logged in another zone get a globe.
  final Duration currentOffset;
  final ValueChanged<MoodEntry> onTapMood;
  final ValueChanged<Interaction> onTapInteraction;

  /// A just-saved entry, shown with a short glow.
  final String? highlightedId;

  /// Keys for rows, so the screen can scroll to one.
  final Map<String, GlobalKey> rowKeys;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: OrbitSpacing.sm),
        child: Column(
          children: [
            for (final (i, entry) in entries.indexed)
              _FadeIn(
                key: ValueKey(entry.id),
                child: switch (entry) {
                  MoodDayEntry(:final mood) => MoodRow(
                    key: rowKeys[entry.id],
                    mood: mood,
                    isFirst: i == 0,
                    isLast: i == entries.length - 1,
                    isInOtherZone: entry.moment.isInOtherZone(currentOffset),
                    isHighlighted: entry.id == highlightedId,
                    onTap: () => onTapMood(mood),
                  ),
                  InteractionDayEntry() => InteractionRow(
                    key: rowKeys[entry.id],
                    entry: entry,
                    isFirst: i == 0,
                    isLast: i == entries.length - 1,
                    isInOtherZone: entry.moment.isInOtherZone(currentOffset),
                    isHighlighted: entry.id == highlightedId,
                    onTap: () => onTapInteraction(entry.interaction),
                  ),
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// Fades and slides a row in the first time it is built.
class _FadeIn extends StatelessWidget {
  const _FadeIn({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 8),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
