import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/presentation/core/utils/date_labels.dart';

void main() {
  test('weekdayDayMonth', () {
    expect(
      DateLabels.weekdayDayMonth(DateTime.utc(2026, 12, 11)),
      'Friday, 11 December',
    );
    expect(
      DateLabels.weekdayDayMonth(DateTime.utc(2027, 1, 3)),
      'Sunday, 3 January',
    );
  });
}
