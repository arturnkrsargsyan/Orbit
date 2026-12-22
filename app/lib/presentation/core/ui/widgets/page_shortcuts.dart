import 'package:auto_route/auto_route.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Keyboard shortcuts for the page they wrap (vault: D039).
///
/// They listen to the keyboard itself rather than to focus, so they work
/// without clicking into the page first. They act only while the page is
/// the one in view: its route on top (no form, sheet or dialog over it) and
/// its tab selected, and not a view kept alive but hidden (People's map
/// behind its list). Keys without Ctrl leave text fields alone, so the
/// arrows still move the cursor while typing.
class PageShortcuts extends StatefulWidget {
  const PageShortcuts({
    required this.shortcuts,
    required this.child,
    super.key,
  });

  final Map<SingleActivator, VoidCallback> shortcuts;
  final Widget child;

  @override
  State<PageShortcuts> createState() => _PageShortcutsState();
}

class _PageShortcutsState extends State<PageShortcuts> {
  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  bool get _inView {
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return false;
    // Hidden views have their tickers off.
    if (!TickerMode.getValuesNotifier(context).value.enabled) return false;
    final route = context.findAncestorWidgetOfExactType<RouteDataScope>();
    return route?.routeData.isActive ?? true;
  }

  static bool get _typing =>
      FocusManager.instance.primaryFocus?.context
          ?.findAncestorWidgetOfExactType<EditableText>() !=
      null;

  bool _onKey(KeyEvent event) {
    if (!mounted || event is KeyUpEvent) return false;
    for (final MapEntry(key: activator, value: action)
        in widget.shortcuts.entries) {
      if (!activator.accepts(event, HardwareKeyboard.instance)) continue;
      if (!_inView || (!activator.control && _typing)) return false;
      action();
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
