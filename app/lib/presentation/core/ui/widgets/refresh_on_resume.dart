import 'package:material_ui/material_ui.dart';
import 'package:orbit/di/locator.dart';

/// When Orbit comes back to the front, open lists read the database again:
/// the home-screen widget may have saved a mood meanwhile, from a process
/// the app's lists don't hear (vault: D043). Only where the widget exists.
class RefreshOnResume extends StatefulWidget {
  const RefreshOnResume({required this.child, super.key});

  final Widget child;

  @override
  State<RefreshOnResume> createState() => _RefreshOnResumeState();
}

/// Stateful for the lifecycle listener.
class _RefreshOnResumeState extends State<RefreshOnResume> {
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    if (Locator.moodWidget.isSupported) {
      _lifecycle = AppLifecycleListener(
        onResume: Locator.dataRefresher.refreshAll,
      );
    }
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
