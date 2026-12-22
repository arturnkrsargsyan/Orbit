import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';

/// The two ways to look at the same people (vault: D054).
enum PeopleView {
  map('Map'),
  list('List');

  const PeopleView(this.label);

  final String label;
}

/// Map | List, at the top of People in both views.
class PeopleViewSwitch extends StatelessWidget {
  const PeopleViewSwitch({
    required this.view,
    required this.onChanged,
    super.key,
  });

  final PeopleView view;
  final ValueChanged<PeopleView> onChanged;

  /// It shares a row with the title or three buttons, so it grows only a
  /// little with the phone's text size.
  static const double _maxTextScale = 1.3;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxTextScale,
      child: SegmentedButton<PeopleView>(
        // Compact to look at; the tap target around it stays 48 high.
        style: SegmentedButton.styleFrom(
          visualDensity: VisualDensity.compact,
          textStyle: context.text.labelMedium,
        ),
        showSelectedIcon: false,
        segments: [
          for (final view in PeopleView.values)
            ButtonSegment(value: view, label: Text(view.label)),
        ],
        selected: {view},
        onSelectionChanged: (views) => onChanged(views.single),
      ),
    );
  }
}
