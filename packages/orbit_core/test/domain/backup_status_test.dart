import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

void main() {
  final start = DateTime.utc(2026, 11, 1, 9);
  DateTime day(int n) => start.add(Duration(days: n));

  test('no reminder in the first 30 days of use', () {
    final status = BackupStatus(lastExport: null, firstUsedAt: start);
    expect(status.isDue(day(29)), isFalse);
    expect(status.isDue(day(30)), isTrue);
  });

  test('a backup restarts the count', () {
    final status = BackupStatus(lastExport: day(20), firstUsedAt: start);
    expect(status.isDue(day(40)), isFalse);
    expect(status.isDue(day(50)), isTrue);
  });

  test('"Not now" quiets it for a week', () {
    final status = BackupStatus(
      lastExport: null,
      firstUsedAt: start,
      snoozedAt: day(31),
    );
    expect(status.isDue(day(37)), isFalse);
    expect(status.isDue(day(38)), isTrue);
  });

  test('a file name for the day', () {
    expect(BackupFile.nameFor(LocalDate(2026, 3, 7)), 'orbit-2026-03-07.orbit');
  });
}
