import 'dart:developer';
import 'dart:math' show Random;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/developer/sample_options.dart';
import 'package:orbit_core/orbit_core.dart';

part 'sample_data_performer_cubit.freezed.dart';
part 'sample_data_performer_state.dart';

/// Debug only: replaces everything with realistic-looking data for trying
/// screens (vault: D018 Sample data without flavors). Settings shows it
/// only in debug builds.
///
/// The data has patterns for Insights to find: mornings a little better
/// than evenings, each person a steady lift or drain on your mood, one
/// mistake that keeps coming back.
@injectable
class SampleDataPerformerCubit extends Cubit<SampleDataPerformerState> {
  SampleDataPerformerCubit(
    this._moods,
    this._people,
    this._interactions,
    this._relations,
    this._plans,
    this._dataReset,
    this._tags,
    this._clock, {
    @ignoreParam Random? random,
  }) : _random = random ?? Random(),
       super(const SampleDataPerformerState.initial());

  final IMoodRepository _moods;
  final IPersonRepository _people;
  final IInteractionRepository _interactions;
  final IRelationRepository _relations;
  final IPlanRepository _plans;
  final IDataResetRepository _dataReset;
  final ITagRepository _tags;
  final Clock _clock;
  final Random _random;

  T _pick<T>(List<T> items) => items[_random.nextInt(items.length)];
  bool _chance(int inEvery) => _random.nextInt(inEvery) == 0;

  /// -[spread] to +[spread].
  int _noise(int spread) => _random.nextInt(2 * spread + 1) - spread;

  /// Deletes everything, then adds sample data as [options] say.
  Future<void> generate(SampleOptions options) async {
    if (state is _InProgress) return;
    emit(const SampleDataPerformerState.inProgress());
    final cleared = (await _dataReset.clearAll()).match((failure) {
      log('SampleData clear: ${failure.message}');
      return false;
    }, (_) => true);
    if (isClosed) return;
    if (!cleared) {
      emit(const SampleDataPerformerState.failure());
      return;
    }

    final now = LocalMoment.now(_clock);
    final people = await _addPeople(options.people, now.date);
    final baselines = <LocalDate, int>{};
    final moods = await _addMoods(options, now, baselines);
    final interactions = await _addInteractions(
      options,
      people,
      now,
      baselines,
    );
    final connections = await _addConnections(people);
    final plans = await _addPlans(people, now.date);
    if (isClosed) return;
    emit(
      SampleDataPerformerState.generated(
        summary:
            '$moods moods, ${people.length} people, $interactions '
            'interactions, $connections connections, $plans plans',
      ),
    );
  }

  /// Deletes everything you logged, for a fresh start. Appearance settings
  /// stay.
  Future<void> clearAll() async {
    if (state is _InProgress) return;
    emit(const SampleDataPerformerState.inProgress());
    final result = await _dataReset.clearAll();
    if (isClosed) return;
    result.match((failure) {
      log('SampleData clear: ${failure.message}');
      emit(const SampleDataPerformerState.failure());
    }, (_) => emit(const SampleDataPerformerState.cleared()));
  }

  Future<List<String>> _tagIds(TagKind kind, List<String> labels) async => [
    for (final label in labels)
      ...(await _tags.findOrCreate(kind, label)).match((failure) {
        log('SampleData tag: ${failure.message}');
        return const <String>[];
      }, (tag) => [tag.id]),
  ];

  /// A day's mood drifts around its own baseline, like real days do.
  static const int _lowestBaseline = 4;
  static const int _baselineSpread = 4;

  /// Moods are logged from 7:00 for 16 hours.
  static const int _firstMinute = 7 * 60;
  static const int _moodMinutes = 16 * 60;

  /// Mornings (before noon) a point better, evenings (from 19:00) a point
  /// worse: "By time of day" has something to show.
  static const int _morningEnds = 12;
  static const int _eveningStarts = 19;

  /// With random days, about one day in this many has no moods.
  static const int _emptyDayEvery = 3;

  static const _tagLabels = [
    'tired',
    'calm',
    'anxious',
    'happy',
    'stressed',
    'focused',
    'grateful',
  ];
  static const _notes = [
    'Slow start',
    'Good walk outside',
    'Too much screen time',
    'Long day at work',
    'Nice dinner',
  ];

  /// Moods for each day of the span, today up to now; [baselines] gets
  /// each day's baseline for the interactions to follow.
  Future<int> _addMoods(
    SampleOptions options,
    LocalMoment now,
    Map<LocalDate, int> baselines,
  ) async {
    final tagIds = await _tagIds(TagKind.mood, _tagLabels);
    var added = 0;
    for (var back = options.span.days - 1; back >= 0; back--) {
      final day = now.date.addDays(-back);
      final baseline = _lowestBaseline + _random.nextInt(_baselineSpread);
      baselines[day] = baseline;
      if (options.moodDays == SampleMoodDays.random &&
          _chance(_emptyDayEvery)) {
        continue;
      }
      final count =
          options.minMoodsADay +
          _random.nextInt(options.maxMoodsADay - options.minMoodsADay + 1);
      for (var i = 0; i < count; i++) {
        final minutes = _firstMinute + _random.nextInt(_moodMinutes);
        final hour = minutes ~/ 60;
        final moment = LocalMoment.fromLocal(
          DateTime(day.year, day.month, day.day, hour, minutes % 60),
          now.offset,
        );
        if (moment.utc.isAfter(now.utc)) continue;
        final timeOfDay = hour < _morningEnds
            ? 1
            : hour >= _eveningStarts
            ? -1
            : 0;
        final input = MoodInput(
          moment: moment,
          score: Score(
            (baseline + timeOfDay + _noise(1)).clamp(Score.min, Score.max),
          ),
          note: _chance(4) ? _pick(_notes) : null,
          tagIds: {
            for (var t = _random.nextInt(3); t > 0 && tagIds.isNotEmpty; t--)
              _pick(tagIds),
          },
        );
        (await _moods.create(input)).match(
          (failure) => log('SampleData mood: ${failure.message}'),
          (_) => added++,
        );
      }
    }
    return added;
  }

  /// Made-up names, put together: no real people.
  static const _firstNames = [
    'Ani',
    'Ben',
    'Chloe',
    'Davit',
    'Elena',
    'Felix',
    'Grace',
    'Hugo',
    'Isla',
    'Jonas',
    'Lilit',
    'Maya',
    'Noah',
    'Olivia',
    'Sam',
    'Tara',
    'Viktor',
    'Wen',
    'Yara',
    'Zoe',
  ];
  static const _lastNames = [
    'Petrosyan',
    'Carter',
    'Martin',
    'Hakobyan',
    'Rossi',
    'Wagner',
    'Kim',
    'Laurent',
    'Murphy',
    'Berg',
    'Sargsyan',
    'Cohen',
    'Silva',
    'Brown',
    'Taylor',
  ];

  /// The [i]th made-up name: every first name once, then again with
  /// surnames shifted along, so up to [SampleOptions.mostPeople] are all
  /// different.
  static String _name(int i) {
    final round = i ~/ _firstNames.length;
    return '${_firstNames[i % _firstNames.length]} '
        '${_lastNames[(round * _surnameShift + i) % _lastNames.length]}';
  }

  /// Moves each round of first names onto other surnames.
  static const int _surnameShift = 7;

  static const _personTags = {
    TagKind.role: ['friend', 'family', 'colleague', 'neighbour', 'mentor'],
    TagKind.feeling: ['love', 'admire', 'trust', 'grateful', 'wary'],
    TagKind.trait: ['kind', 'direct', 'curious', 'funny', 'ambitious'],
    TagKind.habit: ['early riser', 'always late', 'runs daily', 'reads a lot'],
  };
  static const _howWeMet = [
    'At university, same study group',
    'Through a friend’s birthday party',
    'Started at the same company',
    'Neighbours for years',
  ];

  /// [count] people with tags, dates and goals. A couple of birthdays fall
  /// in the coming week, to show the birthday mark.
  Future<List<Person>> _addPeople(int count, LocalDate today) async {
    final tagsByKind = {
      for (final MapEntry(key: kind, value: labels) in _personTags.entries)
        kind: await _tagIds(kind, labels),
    };
    final added = <Person>[];
    for (var i = 0; i < count; i++) {
      final closeness = 2 + _random.nextInt(9);
      // The first two have birthdays in the next few days.
      final birthday = i < 2
          ? today.addDays(1 + i * 3)
          : LocalDate(
              1960 + _random.nextInt(45),
              1 + _random.nextInt(12),
              1,
            ).addDays(_random.nextInt(28));
      final input = PersonInput(
        name: _name(i),
        closeness: Score(closeness.clamp(Score.min, Score.max)),
        desiredCloseness: _chance(2)
            ? Score((closeness + _noise(2)).clamp(Score.min, Score.max))
            : null,
        tagIds: {
          for (final ids in tagsByKind.values)
            if (ids.isNotEmpty && !_chance(3)) _pick(ids),
        },
        birthday: i < 2 || _chance(2)
            ? PartialDate(
                day: birthday.day,
                month: birthday.month,
                year: _chance(3) ? null : birthday.year,
              )
            : PartialDate.empty,
        metDate: _chance(2)
            ? PartialDate(
                month: _chance(2) ? 1 + _random.nextInt(12) : null,
                year: today.year - _random.nextInt(25),
              )
            : PartialDate.empty,
        howWeMet: _chance(2) ? _pick(_howWeMet) : null,
      );
      (await _people.create(input)).match(
        (failure) => log('SampleData person: ${failure.message}'),
        added.add,
      );
    }
    return added;
  }

  static const _interactionTags = ['deep talk', 'work', 'fun', 'argument'];
  static const _mistakeTags = [
    'got defensive',
    'interrupted',
    'didn’t listen',
    'checked my phone',
  ];
  static const _wentWell = [
    'Really listened',
    'Laughed a lot',
    'Said what I meant',
    'Asked good questions',
  ];
  static const _doDifferently = [
    'Ask more about their week',
    'Put the phone away',
    'Let them finish before answering',
    'Say thank you out loud',
  ];

  /// Interactions happen from 9:00 for 13 hours.
  static const int _firstInteractionMinute = 9 * 60;
  static const int _interactionMinutes = 13 * 60;

  /// A mood logged this long before an interaction, give or take, is its
  /// "before".
  static const int _beforeMinutes = 60;

  /// [SampleOptions.interactionsAWeek] over the span, each with a mood
  /// before and after most of the time. Each person lifts or drains your
  /// mood by a steady amount, so "Who lifts you" has something to find.
  Future<int> _addInteractions(
    SampleOptions options,
    List<Person> people,
    LocalMoment now,
    Map<LocalDate, int> baselines,
  ) async {
    if (people.isEmpty) return 0;
    final interactionTags = await _tagIds(
      TagKind.interaction,
      _interactionTags,
    );
    final mistakeTags = await _tagIds(TagKind.mistake, _mistakeTags);
    final moodTags = await _tagIds(TagKind.mood, _tagLabels);
    final lifts = {for (final p in people) p.id: _noise(2)};
    final total =
        (options.span.days / DateTime.daysPerWeek * options.interactionsAWeek)
            .round();

    var added = 0;
    for (var i = 0; i < total; i++) {
      final day = now.date.addDays(-_random.nextInt(options.span.days));
      final minutes =
          _firstInteractionMinute + _random.nextInt(_interactionMinutes);
      final moment = LocalMoment.fromLocal(
        DateTime(day.year, day.month, day.day, minutes ~/ 60, minutes % 60),
        now.offset,
      );
      if (moment.utc.isAfter(now.utc)) continue;
      final who = _pick(people);
      final baseline = baselines[day] ?? _lowestBaseline;
      final lift = lifts[who.id]!;

      if (!_chance(3)) {
        final before = LocalMoment(
          utc: moment.utc.subtract(
            Duration(minutes: _beforeMinutes + _noise(_beforeMinutes ~/ 2)),
          ),
          offset: now.offset,
        );
        await _moods.create(
          MoodInput(
            moment: before,
            score: Score((baseline + _noise(1)).clamp(Score.min, Score.max)),
          ),
        );
      }
      final input = InteractionInput(
        moment: moment,
        participantIds: {who.id, if (_chance(4)) _pick(people).id},
        type: _pick(InteractionType.values),
        rating: _chance(6)
            ? null
            : Score((7 + lift + _noise(2)).clamp(Score.min, Score.max)),
        wentWell: _chance(2) ? _pick(_wentWell) : null,
        doDifferently: _chance(2) ? _pick(_doDifferently) : null,
        tagIds: {
          if (interactionTags.isNotEmpty && _chance(2)) _pick(interactionTags),
          // The first mistake comes back far more than the rest.
          if (mistakeTags.isNotEmpty && _chance(4))
            _chance(2) ? mistakeTags.first : _pick(mistakeTags),
        },
        moodAfter: _chance(3)
            ? null
            : MoodAfterInput(
                score: Score(
                  (baseline + lift + _noise(1)).clamp(Score.min, Score.max),
                ),
                tagIds: {
                  if (moodTags.isNotEmpty && _chance(2)) _pick(moodTags),
                },
              ),
      );
      (await _interactions.create(input)).match(
        (failure) => log('SampleData interaction: ${failure.message}'),
        (_) => added++,
      );
    }
    return added;
  }

  /// Enough to see sentences on several profiles, few enough that the
  /// people don't all know each other.
  static const int connectionCount = 10;

  /// Both kinds: labels that read the same either way round (friend) and
  /// one-way ones (boss, teacher).
  static const _relationLabels = [
    'sister',
    'brother',
    'friend',
    'colleague',
    'boss',
    'teacher',
    'partner',
    'neighbour',
    'cousin',
  ];

  /// Up to [connectionCount] connections, each pair at most once.
  Future<int> _addConnections(List<Person> people) async {
    if (people.length < 2) return 0;
    final labels = await _tagIds(TagKind.relation, _relationLabels);
    final pairs = <(String, String)>{};
    var added = 0;
    // Bounded tries: with few people there are few distinct pairs.
    for (var tries = 0; tries < connectionCount * 4; tries++) {
      if (added == connectionCount || labels.isEmpty) break;
      final from = _pick(people).id;
      final to = _pick(people).id;
      if (from == to ||
          pairs.contains((from, to)) ||
          pairs.contains((to, from))) {
        continue;
      }
      pairs.add((from, to));
      final input = RelationInput(
        fromPersonId: from,
        toPersonId: to,
        labelTagId: _pick(labels),
      );
      (await _relations.create(input)).match(
        (failure) => log('SampleData relation: ${failure.message}'),
        (_) => added++,
      );
    }
    return added;
  }

  static const int planCount = 8;
  static const _planTitles = [
    'Dinner at the new place',
    'Call about the trip',
    'Help with the move',
    'Board games night',
    'Hike up the hill',
    'Send the photos',
    'Coffee and a long walk',
    'Cook together',
  ];

  /// [planCount] plans, one of each kind of time: someday, this year, a
  /// month, days ahead, one still open from last week, one on a birthday
  /// when someone has one, and two that ended.
  Future<int> _addPlans(List<Person> people, LocalDate today) async {
    if (people.isEmpty) return 0;
    final nextMonth = today.month == 12
        ? PlanWhen.inMonth(today.year + 1, 1)
        : PlanWhen.inMonth(today.year, today.month + 1);
    final withBirthday = people
        .where((p) => p.birthday.nextAnniversary(today) != null)
        .firstOrNull;
    final times = [
      PlanWhen.someday,
      PlanWhen.inYear(today.year + 1),
      PlanWhen.inMonth(today.year, today.month),
      nextMonth,
      PlanWhen.onDay(today.addDays(3)),
      PlanWhen.onDay(today.addDays(-5)),
      PlanWhen.onDay(today.addDays(-20)),
      PlanWhen.onDay(today.addDays(-40)),
    ];
    // The last two end: one done, one that didn't happen.
    final endings = {6: PlanStatus.done, 7: PlanStatus.didntHappen};

    var added = 0;
    for (var i = 0; i < planCount; i++) {
      final birthdayPlan = i == 4 && withBirthday != null;
      final person = birthdayPlan ? withBirthday : _pick(people);
      final input = PlanInput(
        title: birthdayPlan ? 'Birthday surprise' : _planTitles[i],
        personIds: {person.id, if (i.isEven) _pick(people).id},
        when: birthdayPlan
            ? PlanWhen.onDay(withBirthday.birthday.nextAnniversary(today)!)
            : times[i],
        note: i == 0 ? 'Ask what they’d like first' : null,
      );
      final created = await _plans.create(input);
      final ending = endings[i];
      await created.match(
        (failure) async => log('SampleData plan: ${failure.message}'),
        (plan) async {
          added++;
          if (ending != null) await _plans.setStatus(plan.id, ending);
        },
      );
    }
    return added;
  }
}
