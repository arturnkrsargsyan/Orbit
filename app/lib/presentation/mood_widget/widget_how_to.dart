import 'package:flutter/foundation.dart';

/// How to add the widget by hand, for launchers and systems that can't place
/// it when asked (all of iOS; vault: D044).
String widgetHowTo(TargetPlatform platform) => switch (platform) {
  TargetPlatform.iOS =>
    'Touch and hold your home screen, tap Edit → Add Widget '
        '(or +), then choose Orbit',
  _ => 'Long-press your home screen, then Widgets → Orbit',
};
