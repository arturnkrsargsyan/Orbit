import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/widgets/early_sign_badge.dart';

/// One insight on the Insights tabs: a title, its content, and what it is
/// based on, always (vault: Product, "Honest insights").
class InsightCard extends StatelessWidget {
  const InsightCard({
    required this.title,
    required this.children,
    this.subtitle,
    this.basis,
    this.earlySign = false,
    this.action,
    super.key,
  });

  final String title;

  /// Under the title: the span or filter it covers.
  final String? subtitle;
  final List<Widget> children;

  /// "Based on 6 interactions · 4 in a group".
  final String? basis;

  /// Below the confident count: worth a look, not yet a finding.
  final bool earlySign;

  /// At the end of the title row, e.g. a filter button.
  final Widget? action;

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
                Expanded(child: Text(title, style: context.text.titleSmall)),
                if (earlySign) const EarlySignBadge(),
                ?action,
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
