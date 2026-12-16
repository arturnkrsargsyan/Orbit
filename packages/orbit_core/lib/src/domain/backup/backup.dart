import 'package:meta/meta.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_date.dart';

/// How many of each thing a backup holds (deleted ones not counted).
@immutable
final class BackupCounts {
  const BackupCounts({
    required this.moods,
    required this.people,
    required this.interactions,
    required this.relations,
    required this.plans,
    required this.tags,
  });

  final int moods;
  final int people;
  final int interactions;
  final int relations;
  final int plans;
  final int tags;

  int get total => moods + people + interactions + relations + plans + tags;

  @override
  bool operator ==(Object other) =>
      other is BackupCounts &&
      other.moods == moods &&
      other.people == people &&
      other.interactions == interactions &&
      other.relations == relations &&
      other.plans == plans &&
      other.tags == tags;

  @override
  int get hashCode =>
      Object.hash(moods, people, interactions, relations, plans, tags);

  @override
  String toString() =>
      'BackupCounts($moods moods, $people people, $interactions '
      'interactions, $relations relations, $plans plans, $tags tags)';
}

/// What an opened backup is, shown before merging it (vault: D038).
@immutable
final class BackupPreview {
  const BackupPreview({
    required this.exportedAt,
    required this.fromThisDevice,
    required this.protected,
    required this.counts,
  });

  /// UTC.
  final DateTime exportedAt;

  /// Made on this installation, rather than another phone or computer.
  final bool fromThisDevice;

  /// Was protected with a password.
  final bool protected;
  final BackupCounts counts;
}

/// An opened backup, ready to merge. Its records stay inside: only the
/// repository that opened it reads them.
final class BackupContents {
  const BackupContents({required this.preview, required this.records});

  final BackupPreview preview;

  /// Table name → its rows, column name → value. For the repository.
  @internal
  final Map<String, List<Map<String, Object?>>> records;
}

/// What a merge did, counted in records you'd recognise (moods, people,
/// …), not the links between them.
@immutable
final class MergeSummary {
  const MergeSummary({
    required this.added,
    required this.updated,
    required this.alreadyHad,
  });

  /// Not here before.
  final int added;

  /// Here, and the backup's version was the newer edit.
  final int updated;

  /// Here already, as new as the backup's or newer.
  final int alreadyHad;

  @override
  bool operator ==(Object other) =>
      other is MergeSummary &&
      other.added == added &&
      other.updated == updated &&
      other.alreadyHad == alreadyHad;

  @override
  int get hashCode => Object.hash(added, updated, alreadyHad);

  @override
  String toString() =>
      'MergeSummary(added $added, updated $updated, already had '
      '$alreadyHad)';
}

/// Where backups stand, for "Last backup: 12 days ago" and the reminder on
/// Today (vault: D038).
@immutable
final class BackupStatus {
  const BackupStatus({
    required this.lastExport,
    required this.firstUsedAt,
    this.snoozedAt,
  });

  /// A reminder comes after this long without a backup.
  static const Duration remindAfter = Duration(days: 30);

  /// "Not now" quiets the reminder for this long.
  static const Duration snoozeFor = Duration(days: 7);

  /// When a backup last left the app (UTC); null if never.
  final DateTime? lastExport;

  /// When Orbit was first used here (UTC). Without any backup, the wait
  /// for a reminder counts from it.
  final DateTime firstUsedAt;

  /// When the reminder was last put off with "Not now" (UTC).
  final DateTime? snoozedAt;

  /// Whether to remind about a backup at [now].
  bool isDue(DateTime now) {
    final since = lastExport ?? firstUsedAt;
    if (now.difference(since) < remindAfter) return false;
    final snoozed = snoozedAt;
    return snoozed == null || now.difference(snoozed) >= snoozeFor;
  }

  @override
  bool operator ==(Object other) =>
      other is BackupStatus &&
      other.lastExport == lastExport &&
      other.firstUsedAt == firstUsedAt &&
      other.snoozedAt == snoozedAt;

  @override
  int get hashCode => Object.hash(lastExport, firstUsedAt, snoozedAt);

  @override
  String toString() =>
      'BackupStatus(last $lastExport, first used $firstUsedAt, snoozed '
      '$snoozedAt)';
}

/// Backup file naming (vault: Backup).
abstract final class BackupFile {
  static const String extension = 'orbit';

  /// "orbit-2026-12-16.orbit".
  static String nameFor(LocalDate day) {
    String two(int n) => n.toString().padLeft(2, '0');
    return 'orbit-${day.year}-${two(day.month)}-${two(day.day)}.$extension';
  }
}
