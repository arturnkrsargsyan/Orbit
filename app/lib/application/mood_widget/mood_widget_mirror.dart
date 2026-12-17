import 'dart:async';
import 'dart:developer';

import 'package:injectable/injectable.dart';
import 'package:orbit/application/mood_widget/mood_widget.dart';
import 'package:orbit_core/orbit_core.dart';

/// Keeps the widget's "Last" line on the newest mood, however it changed:
/// logged, edited, deleted, cleared, imported or synced (vault: D043).
@lazySingleton
class MoodWidgetMirror {
  MoodWidgetMirror(this._moods, this._widget);

  final IMoodRepository _moods;
  final MoodWidget _widget;
  StreamSubscription<Result<MoodEntry?>>? _latest;

  void start() {
    if (!_widget.isSupported) return;
    _latest ??= _moods.watchLatest().listen(
      (result) => result.match(
        (failure) => log('Widget mood: ${failure.message}'),
        (latest) => unawaited(_widget.show(latest)),
      ),
    );
  }

  @disposeMethod
  Future<void> dispose() async {
    await _latest?.cancel();
    _latest = null;
  }
}
