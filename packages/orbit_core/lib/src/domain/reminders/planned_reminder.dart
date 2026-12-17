import 'package:meta/meta.dart';

/// Why a reminder comes (vault: D047).
enum ReminderKind {
  /// At a time you chose.
  daily,

  /// At a random time in your window.
  checkIn,

  /// A while after a low mood.
  followUp,
}

/// One reminder the planner wants on the phone.
@immutable
final class PlannedReminder {
  const PlannedReminder({
    required this.id,
    required this.at,
    required this.kind,
    required this.wallTime,
  });

  /// Unique within one plan; the whole plan replaces the last one.
  final int id;

  /// When it fires, in UTC.
  final DateTime at;

  final ReminderKind kind;

  /// The same moment on the wall clock where it was planned: a [DateTime]
  /// flagged UTC whose fields are the local values, for words like
  /// "morning".
  final DateTime wallTime;

  @override
  bool operator ==(Object other) =>
      other is PlannedReminder &&
      other.id == id &&
      other.at == at &&
      other.kind == kind &&
      other.wallTime == wallTime;

  @override
  int get hashCode => Object.hash(id, at, kind, wallTime);

  @override
  String toString() => 'PlannedReminder($id, ${kind.name}, $wallTime)';
}
