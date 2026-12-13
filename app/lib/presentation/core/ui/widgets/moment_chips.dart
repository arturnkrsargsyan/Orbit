import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// When something happened, as a day chip and a time chip (the mood sheet
/// and the interaction form). Any past date and time can be picked; a
/// future time is refused with a short note.
///
/// The moment itself lives in the form's cubit (it is part of what gets
/// saved). This widget is stateful only for the "That time hasn't happened
/// yet" note: a passing message that belongs to the screen, not to the
/// entry, so it stays out of the cubit.
class MomentChips extends StatefulWidget {
  const MomentChips({
    required this.moment,
    required this.onChanged,
    required this.subject,
    super.key,
  });

  final LocalMoment moment;

  /// Applies a picked wall-clock time; returns false for a future time
  /// (nothing changes then and the note shows).
  final bool Function(DateTime wall) onChanged;

  /// What is being timed, for the pickers' titles: "Day of this mood".
  final String subject;

  @override
  State<MomentChips> createState() => _MomentChipsState();
}

class _MomentChipsState extends State<MomentChips> {
  /// How long the "future time" note stays. Same as a Material snackbar's
  /// default: long enough to read one short line, then it clears itself so
  /// the sheet doesn't keep showing an error that no longer applies.
  static const _futureNoteDuration = Duration(seconds: 4);

  bool _showFutureNote = false;

  /// Hides the note after [_futureNoteDuration]. Restarted on every pick, so
  /// a second refused time gets its full 4 seconds; cancelled on dispose so
  /// it never fires after the sheet has closed.
  Timer? _noteTimer;

  @override
  void dispose() {
    _noteTimer?.cancel();
    super.dispose();
  }

  /// Sends the picked wall time to the form. The cubit refuses a time in the
  /// future (returns false); then the note is shown, otherwise hidden.
  void _apply(DateTime wall) {
    final ok = widget.onChanged(wall);
    _noteTimer?.cancel();
    setState(() => _showFutureNote = !ok);
    if (!ok) {
      _noteTimer = Timer(
        _futureNoteDuration,
        () => mounted ? setState(() => _showFutureNote = false) : null,
      );
    }
  }

  /// Changing the day keeps the time of day. Days after today are greyed
  /// out in the picker.
  Future<void> _pickDay(LocalMoment moment, LocalDate today) async {
    final wall = moment.wallTime;
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(wall.year, wall.month, wall.day),
      firstDate: DateTime(2000),
      lastDate: DateTime(today.year, today.month, today.day),
      helpText: 'Day of this ${widget.subject}',
    );
    if (picked == null || !mounted) return;
    _apply(
      DateTime(picked.year, picked.month, picked.day, wall.hour, wall.minute),
    );
  }

  /// Changing the time keeps the day. The picker can't block future times
  /// by itself, so [_apply] checks.
  Future<void> _pickTime(LocalMoment moment) async {
    final wall = moment.wallTime;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(wall),
      helpText: 'Time of this ${widget.subject}',
    );
    if (picked == null || !mounted) return;
    _apply(
      DateTime(wall.year, wall.month, wall.day, picked.hour, picked.minute),
    );
  }

  @override
  Widget build(BuildContext context) {
    final moment = widget.moment;
    final colors = context.colors;
    final now = LocalMoment.now(Locator.clock);
    final otherZone = moment.isInOtherZone(now.offset);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: OrbitSpacing.sm,
          runSpacing: OrbitSpacing.sm,
          children: [
            ActionChip(
              avatar: const Icon(Icons.calendar_today_outlined, size: 18),
              label: Text(DateLabels.shortDay(moment.date, now.date)),
              tooltip: 'Change the day',
              onPressed: () => _pickDay(moment, now.date),
            ),
            ActionChip(
              avatar: const Icon(Icons.schedule, size: 18),
              label: Text(context.formatTime(moment.wallTime)),
              tooltip: 'Change the time',
              onPressed: () => _pickTime(moment),
            ),
          ],
        ),
        // Logged while travelling: show the zone it was logged in, and what
        // that time is here, so "16:00" isn't mistaken for local time.
        if (otherZone)
          Padding(
            padding: const EdgeInsets.only(
              top: OrbitSpacing.sm,
              left: OrbitSpacing.xs,
            ),
            child: Text(
              '${DateLabels.utcOffset(moment.offset)} · '
              '${context.formatTime(moment.inOffset(now.offset).wallTime)} '
              'your time',
              style: context.text.labelMedium?.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.topLeft,
          child: _showFutureNote
              ? Padding(
                  padding: const EdgeInsets.only(
                    top: OrbitSpacing.sm,
                    left: OrbitSpacing.xs,
                  ),
                  child: Text(
                    'That time hasn’t happened yet.',
                    style: context.text.labelMedium?.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                )
              // Full width even when empty, so AnimatedSize grows the note
              // downwards only, without a sideways jump.
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}
