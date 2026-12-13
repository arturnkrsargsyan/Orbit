import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// The scrolling content of one Insights tab: its sections, one under the
/// other.
class InsightTabBody extends StatelessWidget {
  const InsightTabBody({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        OrbitSpacing.screen,
        OrbitSpacing.md,
        OrbitSpacing.screen,
        OrbitSpacing.xxxl,
      ),
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0) const SizedBox(height: OrbitSpacing.md),
          child,
        ],
      ],
    );
  }
}
