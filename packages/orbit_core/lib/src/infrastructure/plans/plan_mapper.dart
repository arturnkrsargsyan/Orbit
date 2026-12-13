import 'package:drift/drift.dart';
import 'package:orbit_core/src/domain/plans/plan.dart';
import 'package:orbit_core/src/domain/plans/plan_status.dart';
import 'package:orbit_core/src/domain/plans/plan_when.dart';
import 'package:orbit_core/src/infrastructure/core/text_cleaning.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:orbit_core/src/infrastructure/database/record_stamper.dart';

/// Converts between [Plan] and the `plans` table. Pure: the people and the
/// linked interaction's state are loaded by the repository and passed in.
abstract final class PlanMapper {
  static Plan toDomain(
    PlanRow row, {
    required Set<String> personIds,
    required String? interactionId,
  }) {
    final endedAt = row.endedAt;
    return Plan(
      id: row.id,
      title: row.title,
      note: row.note,
      when: PlanWhen(
        year: row.whenYear,
        month: row.whenMonth,
        day: row.whenDay,
      ),
      status: row.status,
      personIds: personIds,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row.createdAt,
        isUtc: true,
      ),
      endedAt: endedAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(endedAt, isUtc: true),
      interactionId: interactionId,
    );
  }

  static PlansCompanion toInsert(PlanInput input, NewRecordStamp stamp) =>
      PlansCompanion.insert(
        id: stamp.id,
        title: input.title.trim(),
        note: Value(cleanText(input.note)),
        whenYear: Value(input.when.year),
        whenMonth: Value(input.when.month),
        whenDay: Value(input.when.day),
        status: PlanStatus.open,
        createdAt: stamp.createdAt,
        updatedAt: stamp.change.updatedAt,
        hlc: stamp.change.hlc,
        deviceId: stamp.change.deviceId,
      );

  static PlansCompanion toUpdate(PlanInput input, ChangeStamp stamp) =>
      PlansCompanion(
        title: Value(input.title.trim()),
        note: Value(cleanText(input.note)),
        whenYear: Value(input.when.year),
        whenMonth: Value(input.when.month),
        whenDay: Value(input.when.day),
        updatedAt: Value(stamp.updatedAt),
        hlc: Value(stamp.hlc),
        deviceId: Value(stamp.deviceId),
      );
}
