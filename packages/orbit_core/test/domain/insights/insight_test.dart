import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

void main() {
  Insight<String> insight(int count) => Insight.of(
    count: count,
    minCount: 3,
    confidentCount: 5,
    compute: () => 'value',
  );

  test('locked, then an early sign, then a finding', () {
    expect(insight(1).strength, InsightStrength.locked);
    expect(insight(1).value, isNull);
    expect(insight(1).remaining, 2);
    expect(insight(3).strength, InsightStrength.earlySign);
    expect(insight(3).value, 'value');
    expect(insight(3).remaining, 0);
    expect(insight(5).strength, InsightStrength.finding);
  });

  test('without a confident count, shown is a finding', () {
    final shown = Insight.of(count: 3, minCount: 3, compute: () => 1);
    expect(shown.strength, InsightStrength.finding);
  });

  test('a rule of its own decides when', () {
    final locked = Insight.when(
      enough: false,
      count: 2,
      minCount: 3,
      compute: () => 1,
    );
    expect(locked.isLocked, isTrue);
    expect(locked.remaining, 1);
    final shown = Insight.when(
      enough: true,
      count: 1,
      minCount: 3,
      compute: () => 1,
    );
    expect(shown.strength, InsightStrength.finding);
  });
}
