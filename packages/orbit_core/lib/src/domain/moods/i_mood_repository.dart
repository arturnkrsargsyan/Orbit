import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_date.dart';
import 'package:orbit_core/src/domain/moods/mood_entry.dart';
import 'package:orbit_core/src/domain/moods/mood_input.dart';

abstract interface class IMoodRepository {
  /// Entries whose own local day is within [from]..[to] (both included),
  /// oldest first. Includes moods logged with interactions.
  Stream<Result<List<MoodEntry>>> watchDays(LocalDate from, LocalDate to);

  /// Every entry, oldest first. For insights, which look at all of it.
  Stream<Result<List<MoodEntry>>> watchAll();

  Stream<Result<MoodEntry>> watch(String id);

  /// Whether any mood was ever logged (and not deleted). Today uses it to
  /// greet a first-time user.
  Stream<Result<bool>> watchHasAny();

  /// The most recent entry by when it happened, or `null` with none. The
  /// home-screen widget shows it (vault: D043).
  Stream<Result<MoodEntry?>> watchLatest();

  FutureResult<MoodEntry> create(MoodInput input);

  FutureResult<MoodEntry> update(String id, MoodInput input);

  FutureResult<Unit> delete(String id);
}
