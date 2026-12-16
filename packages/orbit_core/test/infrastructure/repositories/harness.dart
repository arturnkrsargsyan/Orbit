import 'dart:io';

import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/src/infrastructure/backup/backup_codec.dart';
import 'package:orbit_core/src/infrastructure/backup/backup_repository_impl.dart';
import 'package:orbit_core/src/infrastructure/core/uuid_id_generator.dart';
import 'package:orbit_core/src/infrastructure/data/data_reset_repository_impl.dart';
import 'package:orbit_core/src/infrastructure/database/record_stamper.dart';
import 'package:orbit_core/src/infrastructure/interactions/interaction_repository_impl.dart';
import 'package:orbit_core/src/infrastructure/moods/mood_repository_impl.dart';
import 'package:orbit_core/src/infrastructure/people/person_repository_impl.dart';
import 'package:orbit_core/src/infrastructure/plans/plan_repository_impl.dart';
import 'package:orbit_core/src/infrastructure/relations/relation_repository_impl.dart';
import 'package:orbit_core/src/infrastructure/settings/settings_store.dart';
import 'package:orbit_core/src/infrastructure/sync/record_merger.dart';
import 'package:orbit_core/src/infrastructure/sync/sync_repository_impl.dart';
import 'package:orbit_core/src/infrastructure/sync/transport/sync_client_impl.dart';
import 'package:orbit_core/src/infrastructure/sync/transport/sync_host_impl.dart';
import 'package:orbit_core/src/infrastructure/sync/transport/sync_identity.dart';
import 'package:orbit_core/src/infrastructure/tags/tag_repository_impl.dart';
import 'package:orbit_core/testing.dart';

/// Light key stretching, so backup tests stay fast.
const BackupKdf testKdf = BackupKdf(memory: 64, iterations: 1, parallelism: 1);

/// An in-memory database with every repository, on a [FakeClock]. Two
/// harnesses with different [deviceId]s act as two devices.
class Harness {
  Harness({this.deviceId = 'test-device'}) {
    clock = FakeClock(nowUtc: DateTime.utc(2026, 12, 11, 12));
    db = OrbitDatabase.inMemory();
    final device = DeviceIdentity(deviceId);
    hlc = HlcClock(clock: clock, node: device.id);
    final stamper = RecordStamper(clock, UuidIdGenerator(), hlc, device);
    tags = TagRepositoryImpl(db, stamper);
    people = PersonRepositoryImpl(db, stamper, clock);
    moods = MoodRepositoryImpl(db, stamper);
    interactions = InteractionRepositoryImpl(db, stamper);
    relations = RelationRepositoryImpl(db, stamper);
    plans = PlanRepositoryImpl(db, stamper);
    reset = DataResetRepositoryImpl(db);
    merger = RecordMerger(db, hlc);
    sync = SyncRepositoryImpl(db, merger, clock, device);
    // Real sockets on this machine only, on any free port.
    host = SyncHostImpl(
      db,
      sync,
      SyncIdentityStore(SettingsStore(db)),
      clock,
      device,
      bindAddress: InternetAddress.loopbackIPv4,
      preferredPort: 0,
    );
    client = SyncClientImpl(db, sync, device);
    backup = BackupRepositoryImpl(
      db,
      SettingsStore(db),
      clock,
      merger,
      device,
      kdf: testKdf,
    );
  }

  final String deviceId;
  late final FakeClock clock;
  late final OrbitDatabase db;
  late final HlcClock hlc;
  late final TagRepositoryImpl tags;
  late final PersonRepositoryImpl people;
  late final MoodRepositoryImpl moods;
  late final InteractionRepositoryImpl interactions;
  late final RelationRepositoryImpl relations;
  late final PlanRepositoryImpl plans;
  late final DataResetRepositoryImpl reset;
  late final RecordMerger merger;
  late final SyncRepositoryImpl sync;
  late final SyncHostImpl host;
  late final SyncClientImpl client;
  late final BackupRepositoryImpl backup;

  Future<void> close() async {
    await host.stop();
    await db.close();
  }

  Future<Tag> tag(TagKind kind, String label) async =>
      (await tags.findOrCreate(kind, label)).orThrow();

  Future<Person> person(String name, {Set<String> tagIds = const {}}) async =>
      (await people.create(
        PersonInput(name: name, closeness: Score(5), tagIds: tagIds),
      )).orThrow();
}

extension ResultOrThrow<T> on Either<Failure, T> {
  /// The value, or a test failure with the [Failure].
  T orThrow() => getOrElse((failure) => throw StateError('$failure'));

  Failure failure() =>
      getLeft().toNullable() ?? (throw StateError('Was Right'));
}

extension FirstValue<T> on Stream<Either<Failure, T>> {
  Future<T> firstValue() async => (await first).orThrow();
}
