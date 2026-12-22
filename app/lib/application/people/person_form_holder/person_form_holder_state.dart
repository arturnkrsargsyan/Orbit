part of 'person_form_holder_cubit.dart';

/// A date as typed in the form: day and month from menus, the year as text
/// (so a half-typed "19" isn't mistaken for the year 19).
@freezed
abstract class DateDraft with _$DateDraft {
  const factory DateDraft({
    int? day,
    int? month,
    @Default('') String yearText,
  }) = _DateDraft;

  const DateDraft._();

  factory DateDraft.of(PartialDate date) => DateDraft(
    day: date.day,
    month: date.month,
    yearText: date.year?.toString() ?? '',
  );

  bool get isEmpty => day == null && month == null && yearText.isEmpty;

  int? get year => int.tryParse(yearText);

  /// What's wrong, in plain words, or null when the date is fine. A
  /// birthday needs a day and a month (D027); a date met can be just a year.
  String? error({required bool needsDayAndMonth}) {
    if (isEmpty) return null;
    if (yearText.isNotEmpty && (yearText.length != 4 || year == null)) {
      return 'Use a 4-digit year';
    }
    if (day != null && month == null) return 'Pick a month too';
    if (needsDayAndMonth && (day == null || month == null)) {
      return 'Pick the day and month too';
    }
    return PartialDate.validate(
      day: day,
      month: month,
      year: year,
    ).match((_) => 'That day doesn’t exist in this month', (_) => null);
  }

  /// The date to save; empty when nothing is filled in. Call only when
  /// [error] is null.
  PartialDate toPartialDate() =>
      PartialDate(day: day, month: month, year: year);
}

@freezed
abstract class PersonFormHolderState with _$PersonFormHolderState {
  const factory PersonFormHolderState({
    /// Set when editing an existing person.
    String? editingId,
    @Default('') String name,

    /// Never empty: a new person starts at the middle (Stage 04 answers).
    required Score closeness,
    Score? desiredCloseness,
    @Default(<String>{}) Set<String> tagIds,
    @Default(DateDraft()) DateDraft birthday,
    @Default(DateDraft()) DateDraft metDate,
    @Default('') String howWeMet,
    @Default('') String notes,
    @Default(PhotoUnchanged()) PhotoEdit photo,

    /// Everyone else's names, lower-cased, for the same-name hint.
    @Default(<String>{}) Set<String> otherNames,
  }) = _PersonFormHolderState;

  const PersonFormHolderState._();

  bool get isEditing => editingId != null;

  String? get birthdayError => birthday.error(needsDayAndMonth: true);

  String? get metDateError => metDate.error(needsDayAndMonth: false);

  /// Two Annas are allowed; this only points it out (Stage 04 answers).
  bool get hasSameNameAsSomeone =>
      otherNames.contains(name.trim().toLowerCase());

  bool get canSave =>
      name.trim().isNotEmpty && birthdayError == null && metDateError == null;

  /// What the repository saves, or null while something is missing or wrong.
  PersonInput? toInput() {
    if (!canSave) return null;
    String? clean(String text) => text.trim().isEmpty ? null : text.trim();
    return PersonInput(
      name: name.trim(),
      closeness: closeness,
      desiredCloseness: desiredCloseness,
      howWeMet: clean(howWeMet),
      notes: clean(notes),
      birthday: birthday.toPartialDate(),
      metDate: metDate.toPartialDate(),
      tagIds: tagIds,
      photo: photo,
    );
  }
}
