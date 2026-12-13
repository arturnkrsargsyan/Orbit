import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// One insight on the Insights tabs: a clear title, its period or context
/// small on the right, the content, and what it's based on, always
/// (vault: Product, "Honest insights").
class InsightCard extends StatelessWidget {
  const InsightCard({
    required this.title,
    required this.children,
    this.meta,
    this.subtitle,
    this.basis,
    this.trailing = const [],
    super.key,
  });

  final String title;

  /// Right of the title, small: "last 90 days", "6 – 12 Dec".
  final String? meta;

  /// Under the title: what the card shows, in a few words.
  final String? subtitle;
  final List<Widget> children;

  /// "Based on 6 interactions · 4 in a group".
  final String? basis;

  /// At the end of the title row: a confidence meter, an ⓘ, a button.
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) {
    final secondary = context.text.bodySmall?.copyWith(
      color: context.colors.textSecondary,
    );
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(OrbitSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: context.text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                // Flexible: on a narrow phone the period wraps under
                // itself rather than pushing the row off the card.
                if (meta case final meta?)
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.only(left: OrbitSpacing.sm),
                      child: Text(
                        meta,
                        textAlign: TextAlign.end,
                        style: secondary,
                      ),
                    ),
                  ),
                ...trailing,
              ],
            ),
            if (subtitle case final subtitle?) ...[
              const SizedBox(height: OrbitSpacing.xxs),
              Text(subtitle, style: secondary),
            ],
            for (final child in children) ...[
              const SizedBox(height: OrbitSpacing.md),
              child,
            ],
            if (basis case final basis?) ...[
              const SizedBox(height: OrbitSpacing.md),
              Text(basis, style: secondary),
            ],
          ],
        ),
      ),
    );
  }
}
