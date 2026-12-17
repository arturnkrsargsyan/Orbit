import 'package:orbit/application/mood_widget/mood_widget.dart';
import 'package:orbit_core/orbit_core.dart';

/// Records what the widget was shown.
class FakeMoodWidget implements MoodWidget {
  FakeMoodWidget({this.isSupported = true});

  @override
  final bool isSupported;

  /// Every call to [show], oldest first.
  final List<MoodEntry?> shown = [];
  bool listening = false;

  @override
  Future<void> listenForTaps() async => listening = true;

  @override
  Future<void> show(MoodEntry? latest) async => shown.add(latest);
}
