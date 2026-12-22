import 'package:material_ui/material_ui.dart';

/// Calls [onResume] when Orbit comes back to the front: the phone's own
/// settings or the launcher may have changed what a settings page shows.
class OnResume extends StatefulWidget {
  const OnResume({required this.onResume, required this.child, super.key});

  final VoidCallback onResume;
  final Widget child;

  @override
  State<OnResume> createState() => _OnResumeState();
}

/// Stateful for the lifecycle listener.
class _OnResumeState extends State<OnResume> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => widget.onResume());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
