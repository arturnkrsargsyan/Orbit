import 'package:meta/meta.dart';

/// Records as they travel between devices: table name to rows, each row
/// column name to value (text, whole number or null). Without the local
/// `change_seq`.
typedef RecordSet = Map<String, List<Map<String, Object?>>>;

/// What two devices send each other in one sync (vault: D040), as plain
/// data that turns into JSON and back, so any connection can carry it.
///
/// Each side sends a [SyncHello], then its [SyncChanges] (none or more)
/// and a [SyncDone]; each answers what it received with a [SyncAck].
@immutable
sealed class SyncMessage {
  const SyncMessage();

  /// Reads a message written by [toJson]. Throws [FormatException].
  factory SyncMessage.fromJson(Map<String, Object?> json) {
    T field<T>(String name) => switch (json[name]) {
      final T value => value,
      _ => throw FormatException('Sync message without a valid "$name"'),
    };
    return switch (json['type']) {
      SyncHello._type => SyncHello(
        deviceId: field<String>('deviceId'),
        deviceName: field<String>('deviceName'),
        schemaVersion: field<int>('schemaVersion'),
        sentAt: field<int>('sentAt'),
        since: field<int>('since'),
      ),
      SyncChanges._type => SyncChanges(
        _records(field<Map<String, Object?>>('records')),
      ),
      SyncDone._type => SyncDone(upTo: field<int>('upTo')),
      SyncAck._type => SyncAck(upTo: field<int>('upTo')),
      _ => throw const FormatException('Not a sync message'),
    };
  }

  Map<String, Object?> toJson();

  static RecordSet _records(Map<String, Object?> json) => {
    for (final MapEntry(key: table, value: rows) in json.entries)
      table: switch (rows) {
        final List<Object?> list => [
          for (final row in list)
            switch (row) {
              final Map<String, Object?> map => {
                for (final MapEntry(:key, :value) in map.entries)
                  key: switch (value) {
                    null || String() || int() => value,
                    _ => throw FormatException('Bad value in $table.$key'),
                  },
              },
              _ => throw FormatException('Bad row in $table'),
            },
        ],
        _ => throw FormatException('Bad rows for $table'),
      },
  };
}

/// Who is syncing, and from where the other side should send.
final class SyncHello extends SyncMessage {
  const SyncHello({
    required this.deviceId,
    required this.deviceName,
    required this.schemaVersion,
    required this.sentAt,
    required this.since,
  });

  static const String _type = 'hello';

  final String deviceId;
  final String deviceName;

  /// The database version; both must match.
  final int schemaVersion;

  /// This device's clock, UTC milliseconds, to catch clocks far apart.
  final int sentAt;

  /// The other device's change number up to which its changes are already
  /// here: send only newer ones.
  final int since;

  @override
  Map<String, Object?> toJson() => {
    'type': _type,
    'deviceId': deviceId,
    'deviceName': deviceName,
    'schemaVersion': schemaVersion,
    'sentAt': sentAt,
    'since': since,
  };
}

/// One batch of changed records.
final class SyncChanges extends SyncMessage {
  const SyncChanges(this.records);

  static const String _type = 'changes';

  final RecordSet records;

  /// How many rows, over all tables.
  int get length => records.values.fold(0, (sum, rows) => sum + rows.length);

  @override
  Map<String, Object?> toJson() => {'type': _type, 'records': records};
}

/// The end of one side's changes: everything up to [upTo] was sent.
final class SyncDone extends SyncMessage {
  const SyncDone({required this.upTo});

  static const String _type = 'done';

  /// The sender's change number its changes reach to.
  final int upTo;

  @override
  Map<String, Object?> toJson() => {'type': _type, 'upTo': upTo};
}

/// The other side's changes up to [upTo] are saved here.
final class SyncAck extends SyncMessage {
  const SyncAck({required this.upTo});

  static const String _type = 'ack';

  final int upTo;

  @override
  Map<String, Object?> toJson() => {'type': _type, 'upTo': upTo};
}
