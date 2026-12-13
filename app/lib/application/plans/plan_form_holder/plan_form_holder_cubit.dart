import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'plan_form_holder_cubit.freezed.dart';
part 'plan_form_holder_state.dart';

/// Holds the plan being written in the plan sheet.
@injectable
class PlanFormHolderCubit extends Cubit<PlanFormHolderState> {
  PlanFormHolderCubit(this._people, this._clock)
    : super(const PlanFormHolderState());

  final IPersonRepository _people;
  final Clock _clock;

  /// A title is a line, like a calendar entry.
  static const int titleMaxLength = 120;

  /// A note is for yourself: an idea or two, not a diary.
  static const int noteMaxLength = 500;

  /// Someone added from the picker starts in the middle; their page can say
  /// more later.
  static final Score _newPersonCloseness = Score(5);

  LocalDate get _today => LocalMoment.now(_clock).date;

  PlanFormHolderState? _initial;

  /// Edits since the sheet opened: closing then asks first.
  bool get hasChanges => state != _initial;

  /// A new plan, with [personId] picked when opened from their page, and
  /// [when] when it should start on a time (e.g. their birthday).
  void startNew({String? personId, PlanWhen when = PlanWhen.someday}) =>
      _start(PlanFormHolderState(personIds: {?personId}, when: when));

  void startEdit(Plan plan) => _start(
    PlanFormHolderState(
      editingId: plan.id,
      title: plan.title,
      note: plan.note ?? '',
      personIds: plan.personIds,
      when: plan.when,
    ),
  );

  /// "Move date": the plan as it is, or, once its time has passed, the
  /// same kind of time starting now (a March plan still open in May moves
  /// to May), so one tap often does it.
  void startMove(Plan plan) {
    final today = _today;
    final when = plan.when;
    startEdit(plan);
    if (!when.hasPassed(today)) return;
    emit(
      state.copyWith(
        when: switch (when.kind) {
          PlanWhenKind.someday => when,
          PlanWhenKind.year => PlanWhen.inYear(today.year),
          PlanWhenKind.month => PlanWhen.inMonth(today.year, today.month),
          PlanWhenKind.day => PlanWhen.onDay(today),
        },
      ),
    );
  }

  void _start(PlanFormHolderState initial) {
    _initial = initial;
    emit(initial);
  }

  void setTitle(String title) =>
      emit(state.copyWith(title: _limit(title, titleMaxLength)));

  void setNote(String note) =>
      emit(state.copyWith(note: _limit(note, noteMaxLength)));

  void togglePerson(String id) {
    final ids = {...state.personIds};
    if (!ids.remove(id)) ids.add(id);
    emit(state.copyWith(personIds: ids));
  }

  /// Adds someone new with just [name] and picks them. False if they
  /// couldn't be saved.
  Future<bool> addPerson(String name) async {
    final result = await _people.create(
      PersonInput(name: name, closeness: _newPersonCloseness),
    );
    return result.match((_) => false, (person) {
      if (!isClosed) {
        emit(state.copyWith(personIds: {...state.personIds, person.id}));
      }
      return true;
    });
  }

  /// Switches how precise the time is, keeping what fits: a day keeps its
  /// month and year when going to "a month". Starting fresh, it begins at
  /// today, so the common case is one tap.
  void setKind(PlanWhenKind kind) {
    final today = _today;
    final when = state.when;
    final year = when.year ?? today.year;
    final month = when.month ?? (year == today.year ? today.month : 1);
    emit(
      state.copyWith(
        when: switch (kind) {
          PlanWhenKind.someday => PlanWhen.someday,
          PlanWhenKind.year => PlanWhen.inYear(year),
          PlanWhenKind.month => PlanWhen.inMonth(year, month),
          PlanWhenKind.day => PlanWhen.onDay(
            when.date ??
                (when.month == null ? today : LocalDate(year, month, 1)),
          ),
        },
      ),
    );
  }

  void setWhen(PlanWhen when) => emit(state.copyWith(when: when));

  static String _limit(String text, int max) =>
      text.length > max ? text.substring(0, max) : text;
}
