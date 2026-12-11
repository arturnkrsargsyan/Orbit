import 'package:injectable/injectable.dart';
import 'package:orbit_core/src/domain/core/clock.dart';

/// [Clock] backed by the device clock.
@LazySingleton(as: Clock)
class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime nowUtc() => DateTime.now().toUtc();

  @override
  Duration currentUtcOffset() => DateTime.now().timeZoneOffset;
}
