import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/layout/breakpoints.dart';

/// The scrolling content of one Insights tab: its sections one under the
/// other, or in two columns on a wide screen (Stage 09 answers).
class InsightTabBody extends StatelessWidget {
  const InsightTabBody({required this.children, super.key});

  final List<Widget> children;

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(
    OrbitSpacing.screen,
    OrbitSpacing.md,
    OrbitSpacing.screen,
    OrbitSpacing.xxxl,
  );

  static const double _gap = OrbitSpacing.md;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < OrbitBreakpoints.twoColumns) {
          return ListView(padding: _padding, children: _spaced(children));
        }
        // Alternating, so both columns start with the first things to see.
        final left = [
          for (final (i, child) in children.indexed)
            if (i.isEven) child,
        ];
        final right = [
          for (final (i, child) in children.indexed)
            if (i.isOdd) child,
        ];
        return SingleChildScrollView(
          padding: _padding,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _spaced(left),
                ),
              ),
              const SizedBox(width: _gap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _spaced(right),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static List<Widget> _spaced(List<Widget> children) => [
    for (final (i, child) in children.indexed) ...[
      if (i > 0) const SizedBox(height: _gap),
      child,
    ],
  ];
}
