import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/mood_widget/mood_widget.dart';
import 'package:orbit/application/mood_widget/mood_widget_tap.dart';
import 'package:orbit_core/orbit_core.dart';

/// Saves a widget tap as a mood, through the normal repository
/// (vault: D008, D043), then shows the widget what was stored.
@injectable
class WidgetMoodSaver {
  WidgetMoodSaver(this._moods, this._widget);

  final IMoodRepository _moods;
  final MoodWidget _widget;

  FutureResult<Unit> save(MoodWidgetTap tap) async {
    final local = tap.at.toLocal();
    final saved = await _moods.create(
      MoodInput(
        moment: LocalMoment.fromStorage(
          tap.at.millisecondsSinceEpoch,
          local.timeZoneOffset.inMinutes,
        ),
        score: tap.score,
      ),
    );
    // Whatever happened, the widget shows what is really stored: the tap's
    // instant answer is replaced, or undone if the save failed.
    final latest = await _moods.watchLatest().first;
    await _widget.show(latest.toNullable());
    return saved.map((_) => unit);
  }
}
