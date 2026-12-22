import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/presentation/backup/widgets/backup_labels.dart';
import 'package:orbit_core/orbit_core.dart';

void main() {
  final today = LocalDate(2026, 12, 16);
  const yerevan = Duration(hours: 4);

  test('numbers get thousands commas', () {
    expect(BackupLabels.number(7), '7');
    expect(BackupLabels.number(999), '999');
    expect(BackupLabels.number(1200), '1,200');
    expect(BackupLabels.number(1234567), '1,234,567');
  });

  test('counts leave empty kinds out and say people', () {
    expect(
      BackupLabels.counts(
        const BackupCounts(
          moods: 1,
          people: 2,
          interactions: 0,
          relations: 1,
          plans: 0,
          tags: 5,
        ),
      ),
      ['1 mood', '2 people', '1 relation', '5 tags'],
    );
  });

  test('when it was made, on the device’s clock', () {
    BackupPreview made(DateTime utc, {bool here = false}) => BackupPreview(
      exportedAt: utc,
      fromThisDevice: here,
      protected: false,
      counts: const BackupCounts(
        moods: 0,
        people: 0,
        interactions: 0,
        relations: 0,
        plans: 0,
        tags: 0,
      ),
    );
    // 21:00 UTC on the 15th is already the 16th in Yerevan.
    expect(
      BackupLabels.made(
        made(DateTime.utc(2026, 12, 15, 21), here: true),
        today,
        yerevan,
      ),
      'Made today on this device',
    );
    expect(
      BackupLabels.made(made(DateTime.utc(2026, 3, 2, 9)), today, yerevan),
      'Made 2 March on another device',
    );
    expect(
      BackupLabels.made(made(DateTime.utc(2025, 3, 2, 9)), today, yerevan),
      'Made 2 March 2025 on another device',
    );
  });

  test('last backup', () {
    expect(BackupLabels.last(null, today, yerevan), 'No backup yet');
    expect(
      BackupLabels.last(DateTime.utc(2026, 12, 16, 5), today, yerevan),
      'Last backup: today',
    );
    expect(
      BackupLabels.last(DateTime.utc(2026, 12, 4, 5), today, yerevan),
      'Last backup: 1 week ago',
    );
    // On Settings' row, beside the word Backup.
    expect(BackupLabels.lastShort(null, today, yerevan), 'Never');
    expect(
      BackupLabels.lastShort(DateTime.utc(2026, 12, 4, 5), today, yerevan),
      '1 week ago',
    );
  });

  test('a merge with nothing new says so', () {
    const none = MergeSummary(added: 0, updated: 0, alreadyHad: 40);
    expect(BackupLabels.merged(none), contains('Nothing new'));
    expect(BackupLabels.summary(none), ['Already had 40']);
  });
}
