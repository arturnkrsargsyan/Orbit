import 'dart:developer';
import 'dart:math' show Random;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'sample_data_performer_cubit.freezed.dart';
part 'sample_data_performer_state.dart';

/// Debug only: fills the app with realistic-looking data for trying screens
/// (vault: D018 Sample data without flavors). Settings shows it only in
/// debug builds.
@injectable
class SampleDataPerformerCubit extends Cubit<SampleDataPerformerState> {
  SampleDataPerformerCubit(
    this._moods,
    this._people,
    this._interactions,
    this._relations,
    this._tags,
    this._clock, {
    @ignoreParam Random? random,
  }) : _random = random ?? Random(),
       super(const SampleDataPerformerState.initial());

  final IMoodRepository _moods;
  final IPersonRepository _people;
  final IInteractionRepository _interactions;
  final IRelationRepository _relations;
  final ITagRepository _tags;
  final Clock _clock;
  final Random _random;

  static const int days = 14;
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

  /// Adds 2–5 moods a day for the last [days] days (today up to now).
  Future<void> addSampleMoods() async {
    if (state is _InProgress) return;
    emit(const SampleDataPerformerState.inProgress());

    final tagIds = <String>[];
    for (final label in _tagLabels) {
      (await _tags.findOrCreate(TagKind.mood, label)).match(
        (failure) => log('SampleData tag: ${failure.message}'),
        (tag) => tagIds.add(tag.id),
      );
    }

    final now = LocalMoment.now(_clock);
    var added = 0;
    for (var back = days - 1; back >= 0; back--) {
      final day = now.date.addDays(-back);
      // Each day drifts around its own baseline, like real days do.
      final baseline = 3 + _random.nextInt(5);
      final count = 2 + _random.nextInt(4);
      for (var i = 0; i < count; i++) {
        final minutes = 7 * 60 + _random.nextInt(16 * 60);
        final moment = LocalMoment.fromLocal(
          DateTime(day.year, day.month, day.day, minutes ~/ 60, minutes % 60),
          now.offset,
        );
        if (moment.utc.isAfter(now.utc)) continue;
        final score = (baseline + _random.nextInt(5) - 2).clamp(1, 10);
        final input = MoodInput(
          moment: moment,
          score: Score(score),
          note: _random.nextInt(4) == 0
              ? _notes[_random.nextInt(_notes.length)]
              : null,
          tagIds: {
            for (var t = _random.nextInt(3); t > 0 && tagIds.isNotEmpty; t--)
              tagIds[_random.nextInt(tagIds.length)],
          },
        );
        (await _moods.create(input)).match(
          (failure) => log('SampleData mood: ${failure.message}'),
          (_) => added++,
        );
      }
    }
    if (isClosed) return;
    emit(SampleDataPerformerState.success(count: added, what: 'moods'));
  }

  /// Made-up first names: no real people.
  static const _names = [
    'Ani Petrosyan',
    'Ben Carter',
    'Chloe Martin',
    'Davit Hakobyan',
    'Elena Rossi',
    'Felix Wagner',
    'Grace Kim',
    'Hugo Laurent',
    'Isla Murphy',
    'Jonas Berg',
    'Lilit Sargsyan',
    'Maya Cohen',
    'Noah Silva',
    'Olivia Brown',
    'Sam Taylor',
  ];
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
  static const _contactGoals = [7, 14, 30, 90];

  /// Adds [_names.length] people with tags, dates and goals. A couple of
  /// birthdays fall in the coming week, to show the birthday mark.
  Future<void> addSamplePeople() async {
    if (state is _InProgress) return;
    emit(const SampleDataPerformerState.inProgress());

    final tagsByKind = <TagKind, List<String>>{};
    for (final MapEntry(key: kind, value: labels) in _personTags.entries) {
      for (final label in labels) {
        (await _tags.findOrCreate(kind, label)).match(
          (failure) => log('SampleData tag: ${failure.message}'),
          (tag) => (tagsByKind[kind] ??= []).add(tag.id),
        );
      }
    }

    final today = LocalMoment.now(_clock).date;
    T pick<T>(List<T> items) => items[_random.nextInt(items.length)];
    bool chance(int inEvery) => _random.nextInt(inEvery) == 0;
    var added = 0;
    for (var i = 0; i < _names.length; i++) {
      final closeness = 2 + _random.nextInt(9);
      // The first two have birthdays in the next few days.
      final birthday = i < 2
          ? today.addDays(1 + i * 3)
          : LocalDate(
              1960 + _random.nextInt(45),
              1 + _random.nextInt(12),
              1,
            ).addDays(_random.nextInt(28));
      final metYear = today.year - _random.nextInt(25);
      final input = PersonInput(
        name: _names[i],
        closeness: Score(closeness.clamp(Score.min, Score.max)),
        desiredCloseness: chance(2)
            ? Score((closeness + _random.nextInt(5) - 2).clamp(1, 10))
            : null,
        tagIds: {
          for (final ids in tagsByKind.values)
            if (!chance(3)) pick(ids),
        },
        birthday: i < 2 || chance(2)
            ? PartialDate(
                day: birthday.day,
                month: birthday.month,
                year: chance(3) ? null : birthday.year,
              )
            : PartialDate.empty,
        metDate: chance(2)
            ? PartialDate(
                month: chance(2) ? 1 + _random.nextInt(12) : null,
                year: metYear,
              )
            : PartialDate.empty,
        howWeMet: chance(2) ? pick(_howWeMet) : null,
        contactGoalDays: chance(2) ? pick(_contactGoals) : null,
      );
      (await _people.create(input)).match(
        (failure) => log('SampleData person: ${failure.message}'),
        (_) => added++,
      );
    }
    if (isClosed) return;
    emit(SampleDataPerformerState.success(count: added, what: 'people'));
  }

  /// How many sample interactions, spread over [interactionDays]: about
  /// one every day and a half, a busy but believable social life.
  static const int interactionCount = 40;
  static const int interactionDays = 60;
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

  /// Adds [interactionCount] interactions with the people who aren't
  /// archived, over the last [interactionDays] days: mostly one person,
  /// sometimes two, with ratings, notes, tags and now and then a mood
  /// after.
  Future<void> addSampleInteractions() async {
    if (state is _InProgress) return;
    final people = (await _people.watchAll().first).getOrElse((_) => []);
    if (isClosed) return;
    if (people.isEmpty) {
      emit(const SampleDataPerformerState.needsPeople());
      return;
    }
    emit(const SampleDataPerformerState.inProgress());

    Future<List<String>> tagIds(TagKind kind, List<String> labels) async => [
      for (final label in labels)
        ...(await _tags.findOrCreate(kind, label)).match((failure) {
          log('SampleData tag: ${failure.message}');
          return const <String>[];
        }, (tag) => [tag.id]),
    ];
    final interactionTags = await tagIds(TagKind.interaction, _interactionTags);
    final mistakeTags = await tagIds(TagKind.mistake, _mistakeTags);
    final moodTags = await tagIds(TagKind.mood, _tagLabels);

    final now = LocalMoment.now(_clock);
    T pick<T>(List<T> items) => items[_random.nextInt(items.length)];
    bool chance(int inEvery) => _random.nextInt(inEvery) == 0;
    var added = 0;
    for (var i = 0; i < interactionCount; i++) {
      final day = now.date.addDays(-_random.nextInt(interactionDays));
      final minutes = 8 * 60 + _random.nextInt(14 * 60);
      final moment = LocalMoment.fromLocal(
        DateTime(day.year, day.month, day.day, minutes ~/ 60, minutes % 60),
        now.offset,
      );
      if (moment.utc.isAfter(now.utc)) continue;
      final rating = 3 + _random.nextInt(8);
      final input = InteractionInput(
        moment: moment,
        participantIds: {pick(people).id, if (chance(4)) pick(people).id},
        type: pick(InteractionType.values),
        rating: chance(6) ? null : Score(rating.clamp(Score.min, Score.max)),
        wentWell: chance(2) ? pick(_wentWell) : null,
        doDifferently: chance(2) ? pick(_doDifferently) : null,
        tagIds: {
          if (chance(2)) pick(interactionTags),
          if (chance(3)) pick(mistakeTags),
        },
        moodAfter: chance(3)
            ? MoodAfterInput(
                score: Score((rating + _random.nextInt(3) - 1).clamp(1, 10)),
                tagIds: {if (chance(2)) pick(moodTags)},
              )
            : null,
      );
      (await _interactions.create(input)).match(
        (failure) => log('SampleData interaction: ${failure.message}'),
        (_) => added++,
      );
    }
    if (isClosed) return;
    emit(SampleDataPerformerState.success(count: added, what: 'interactions'));
  }

  /// How many sample connections: enough to see sentences on several
  /// profiles, few enough that the people don't all know each other.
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

  /// Adds up to [connectionCount] connections between people who aren't
  /// archived, each pair at most once.
  Future<void> addSampleConnections() async {
    if (state is _InProgress) return;
    final people = (await _people.watchAll().first).getOrElse((_) => []);
    if (isClosed) return;
    if (people.length < 2) {
      emit(const SampleDataPerformerState.needsPeople());
      return;
    }
    emit(const SampleDataPerformerState.inProgress());

    final labels = <String>[];
    for (final label in _relationLabels) {
      (await _tags.findOrCreate(TagKind.relation, label)).match(
        (failure) => log('SampleData tag: ${failure.message}'),
        (tag) => labels.add(tag.id),
      );
    }
    final pairs = <(String, String)>{};
    var added = 0;
    // Bounded tries: with few people there are few distinct pairs.
    for (var tries = 0; tries < connectionCount * 4; tries++) {
      if (added == connectionCount || labels.isEmpty) break;
      final from = people[_random.nextInt(people.length)].id;
      final to = people[_random.nextInt(people.length)].id;
      if (from == to ||
          pairs.contains((from, to)) ||
          pairs.contains((to, from))) {
        continue;
      }
      pairs.add((from, to));
      final input = RelationInput(
        fromPersonId: from,
        toPersonId: to,
        labelTagId: labels[_random.nextInt(labels.length)],
      );
      (await _relations.create(input)).match(
        (failure) => log('SampleData relation: ${failure.message}'),
        (_) => added++,
      );
    }
    if (isClosed) return;
    emit(SampleDataPerformerState.success(count: added, what: 'connections'));
  }
}
