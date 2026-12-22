import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/layout/readable_width.dart';

/// Settings, and every page behind its rows: a title and cards with real
/// space between them (vault: D056).
class SettingsPage extends StatelessWidget {
  const SettingsPage({required this.title, required this.children, super.key});

  final String title;

  /// Mostly SettingsCards.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(
        OrbitSpacing.screen,
        OrbitSpacing.sm,
        OrbitSpacing.screen,
        OrbitSpacing.xl,
      ).readable(context),
      children: [
        for (final (index, child) in children.indexed) ...[
          if (index > 0) const SizedBox(height: OrbitSpacing.xl),
          child,
        ],
      ],
    ),
  );
}
