import 'package:material_ui/material_ui.dart';

/// One of two views in the same place: hidden it takes no taps, keys or
/// focus and doesn't animate, but keeps its state for when you come back.
class KeptView extends StatelessWidget {
  const KeptView({required this.isShown, required this.child, super.key});

  final bool isShown;
  final Widget child;

  @override
  Widget build(BuildContext context) => ExcludeFocus(
    excluding: !isShown,
    child: Visibility(visible: isShown, maintainState: true, child: child),
  );
}
