import 'package:injectable/injectable.dart';
import 'package:meta/meta.dart';
import 'package:orbit_core/src/domain/core/clock.dart';
import 'package:orbit_core/src/domain/core/id_generator.dart';
import 'package:orbit_core/src/domain/sync/device_identity.dart';
import 'package:orbit_core/src/domain/sync/hlc.dart';

/// The sync columns for one change: when, in what order, by which device.
@immutable
final class ChangeStamp {
  const ChangeStamp({
    required this.updatedAt,
    required this.hlc,
    required this.deviceId,
  });

  /// UTC milliseconds. Also used as `deleted_at` for a soft delete.
  final int updatedAt;
  final String hlc;
  final String deviceId;
}

/// The sync columns for a new row: a [ChangeStamp] plus ID and creation time.
@immutable
final class NewRecordStamp {
  const NewRecordStamp({
    required this.id,
    required this.createdAt,
    required this.change,
  });

  /// A new UUID v7. Link tables (composite keys) ignore it.
  final String id;

  /// UTC milliseconds; equals `change.updatedAt`.
  final int createdAt;
  final ChangeStamp change;
}

/// The one place that fills the sync columns, so no repository can forget or
/// get them wrong. Every insert, update and soft delete asks it for a stamp.
@lazySingleton
class RecordStamper {
  RecordStamper(this._clock, this._ids, this._hlc, this._device);

  final Clock _clock;
  final IdGenerator _ids;
  final HlcClock _hlc;
  final DeviceIdentity _device;

  NewRecordStamp forInsert() {
    final change = forChange();
    return NewRecordStamp(
      id: _ids.newId(),
      createdAt: change.updatedAt,
      change: change,
    );
  }

  /// For an update or a soft delete.
  ChangeStamp forChange() => ChangeStamp(
    updatedAt: _clock.nowUtc().millisecondsSinceEpoch,
    hlc: _hlc.tick().toString(),
    deviceId: _device.id,
  );
}
