import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// What Today shows under the logger when a day has nothing logged.
enum DayMessageKind {
  /// No mood was ever logged.
  welcome,

  /// Today, nothing yet.
  emptyToday,

  /// A past day with nothing logged.
  emptyPastDay,

  /// The day couldn't be loaded.
  failure,
}

class DayMessage extends StatelessWidget {
  const DayMessage({required this.kind, this.onRetry, super.key});

  final DayMessageKind kind;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (icon, title, message) = switch (kind) {
      DayMessageKind.welcome => (
        Icons.wb_sunny_outlined,
        'Welcome to Orbit',
        'Tap a number above to log how you feel right now. Add tags or a '
            'note if you like, and log as often as you want. Your day fills '
            'in here.',
      ),
      DayMessageKind.emptyToday => (
        Icons.edit_note,
        'Nothing logged yet today',
        'How you feel right now is a good start.',
      ),
      DayMessageKind.emptyPastDay => (
        Icons.event_note_outlined,
        'Nothing logged on this day',
        'Tap a number above to add a mood, or log an interaction.',
      ),
      DayMessageKind.failure => (
        Icons.cloud_off_outlined,
        'Couldn’t load this day',
        'Something went wrong while reading this day.',
      ),
    };
    final isWelcome = kind == DayMessageKind.welcome;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(OrbitSpacing.xl),
      decoration: BoxDecoration(
        color: isWelcome ? colors.accentSoft : Colors.transparent,
        borderRadius: OrbitRadii.lgAll,
        border: isWelcome ? null : Border.all(color: colors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 28, color: isWelcome ? colors.accent : null),
          const SizedBox(height: OrbitSpacing.md),
          Text(
            title,
            textAlign: TextAlign.center,
            style: context.text.titleMedium,
          ),
          const SizedBox(height: OrbitSpacing.xs),
          Text(
            message,
            textAlign: TextAlign.center,
            style: context.text.bodyMedium?.copyWith(
              color: colors.textSecondary,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: OrbitSpacing.lg),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ],
      ),
    );
  }
}
