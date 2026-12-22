import 'package:orbit/application/backup/backup_import_performer/backup_import_performer_cubit.dart';
import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// Wording for backup export and import (vault: D038).
abstract final class BackupLabels {
  /// "1,200".
  static String number(int n) {
    final digits = n.toString();
    final out = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      // A comma before every group of three from the right.
      if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
      out.write(digits[i]);
    }
    return out.toString();
  }

  static String _count(int n, String noun, [String? plural]) =>
      '${number(n)} ${n == 1 ? noun : plural ?? '${noun}s'}';

  /// What a backup holds, biggest things first, empty kinds left out:
  /// ["1,200 moods", "60 people", "300 interactions"].
  static List<String> counts(BackupCounts c) => [
    if (c.moods > 0) _count(c.moods, 'mood'),
    if (c.people > 0) _count(c.people, 'person', 'people'),
    if (c.interactions > 0) _count(c.interactions, 'interaction'),
    if (c.relations > 0) _count(c.relations, 'relation'),
    if (c.plans > 0) _count(c.plans, 'plan'),
    if (c.tags > 0) _count(c.tags, 'tag'),
  ];

  /// The day of a UTC moment, on the device's clock ([offset] from UTC).
  static LocalDate _dayOf(DateTime utc, Duration offset) =>
      LocalDate.of(utc.add(offset));

  /// "Made 12 December on this device", "Made today on another device".
  static String made(BackupPreview preview, LocalDate today, Duration offset) {
    final day = _dayOf(preview.exportedAt, offset);
    final when = DateLabels.dayTitle(day, today);
    final date = when == 'Today' || when == 'Yesterday'
        ? when.toLowerCase()
        : day.year == today.year
        ? '${day.day} ${DateLabels.months[day.month - 1]}'
        : '${day.day} ${DateLabels.months[day.month - 1]} ${day.year}';
    final where = preview.fromThisDevice ? 'this device' : 'another device';
    return 'Made $date on $where';
  }

  /// The summary lines after a merge, empty kinds left out.
  static List<String> summary(MergeSummary s) => [
    if (s.added > 0) 'Added ${number(s.added)}',
    if (s.updated > 0) 'Updated ${number(s.updated)}',
    if (s.alreadyHad > 0) 'Already had ${number(s.alreadyHad)}',
  ];

  /// The headline after a merge.
  static String merged(MergeSummary s) => s.added + s.updated == 0
      ? 'Nothing new: you already had all of it'
      : 'Backup merged';

  static String problem(BackupImportProblem problem) => switch (problem) {
    BackupImportProblem.notABackup =>
      'This file isn’t an Orbit backup, or it’s damaged.',
    BackupImportProblem.damaged =>
      'This backup is damaged, so nothing was merged.',
    BackupImportProblem.fromNewerApp =>
      'This backup was made by a newer Orbit. Update the app to open it.',
    BackupImportProblem.unexpected =>
      'Couldn’t read the backup. Please try again.',
  };

  /// "Last backup: 12 days ago", "Last backup: today", "No backup yet".
  static String last(DateTime? at, LocalDate today, Duration offset) {
    if (at == null) return 'No backup yet';
    final day = _dayOf(at, offset);
    return 'Last backup: ${DateLabels.lastDay(day, today).toLowerCase()}';
  }

  /// The same beside the word Backup: "12 days ago", "Today", "Never".
  static String lastShort(DateTime? at, LocalDate today, Duration offset) =>
      at == null ? 'Never' : DateLabels.lastDay(_dayOf(at, offset), today);
}
