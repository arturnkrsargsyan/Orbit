import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/insights/i_insight_data_repository.dart';
import 'package:orbit_core/src/domain/insights/insight_data.dart';
import 'package:orbit_core/src/domain/interactions/i_interaction_repository.dart';
import 'package:orbit_core/src/domain/interactions/interaction.dart';
import 'package:orbit_core/src/domain/moods/i_mood_repository.dart';
import 'package:orbit_core/src/domain/moods/mood_entry.dart';
import 'package:orbit_core/src/domain/people/i_person_repository.dart';
import 'package:orbit_core/src/domain/people/person.dart';
import 'package:orbit_core/src/domain/plans/i_plan_repository.dart';
import 'package:orbit_core/src/domain/plans/plan.dart';

/// Joins the moods, interactions, people and plans streams: emits once all
/// four have a value, then on every change. Built on the repositories, so
/// it works the same over fakes.
@LazySingleton(as: IInsightDataRepository)
class InsightDataRepositoryImpl implements IInsightDataRepository {
  InsightDataRepositoryImpl(
    this._moods,
    this._interactions,
    this._people,
    this._plans,
  );

  final IMoodRepository _moods;
  final IInteractionRepository _interactions;
  final IPersonRepository _people;
  final IPlanRepository _plans;

  @override
  Stream<Result<InsightData>> watch() {
    final sources = <Stream<Result<Object>>>[
      _moods.watchAll(),
      _interactions.watchAll(),
      _people.watchAll(includeArchived: true),
      _plans.watchAll(),
    ];
    final latest = List<Result<Object>?>.filled(sources.length, null);
    final subscriptions = <StreamSubscription<Result<Object>>>[];
    late final StreamController<Result<InsightData>> controller;

    void emit() {
      if (latest.contains(null)) return;
      for (final result in latest) {
        final failure = result!.getLeft().toNullable();
        if (failure != null) {
          controller.add(Left(failure));
          return;
        }
      }
      // No getOrElse: its fallback would be typed for Result<Object> and
      // fail the runtime check of the list type underneath.
      Object value(int i) => latest[i]!.getRight().toNullable()!;
      controller.add(
        Right(
          InsightData(
            moods: value(0) as List<MoodEntry>,
            interactions: value(1) as List<Interaction>,
            people: value(2) as List<Person>,
            plans: value(3) as List<Plan>,
          ),
        ),
      );
    }

    controller = StreamController(
      onListen: () {
        for (var i = 0; i < sources.length; i++) {
          subscriptions.add(
            sources[i].listen((result) {
              latest[i] = result;
              emit();
            }, onError: controller.addError),
          );
        }
      },
      onCancel: () async {
        for (final subscription in subscriptions) {
          await subscription.cancel();
        }
        await controller.close();
      },
    );
    return controller.stream;
  }
}
