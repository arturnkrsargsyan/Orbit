import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// A group of settings rows under one clear title (vault: D056).
class SettingsCard extends StatelessWidget {
  const SettingsCard({required this.children, this.title, super.key});

  /// Null where the page's own title says it already.
  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: OrbitSpacing.sm),
      // The card is already inset from the screen's edge, so its rows sit
      // closer to the card's than a list's rows do to the screen's.
      child: ListTileTheme.merge(
        contentPadding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title case final title?)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  OrbitSpacing.lg,
                  OrbitSpacing.sm,
                  OrbitSpacing.lg,
                  OrbitSpacing.xs,
                ),
                child: Semantics(
                  header: true,
                  child: Text(title, style: context.text.titleMedium),
                ),
              ),
            ...children,
          ],
        ),
      ),
    ),
  );
}
