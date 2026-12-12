import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit_core/orbit_core.dart';

/// A titled card on a person's page.
class PersonSection extends StatelessWidget {
  const PersonSection({required this.title, required this.children, super.key});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(OrbitSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: context.text.titleSmall),
            for (final child in children) ...[
              const SizedBox(height: OrbitSpacing.md),
              child,
            ],
          ],
        ),
      ),
    );
  }
}

/// A small label over a value inside a [PersonSection].
class PersonFact extends StatelessWidget {
  const PersonFact({required this.label, required this.child, super.key});

  PersonFact.text({required this.label, required String text, super.key})
    : child = _FactText(text);

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.text.labelMedium?.copyWith(
            color: context.colors.textSecondary,
          ),
        ),
        const SizedBox(height: OrbitSpacing.xxs),
        child,
      ],
    );
  }
}

class _FactText extends StatelessWidget {
  const _FactText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: context.text.bodyMedium);
}

/// Read-only tags as quiet chips.
class TagList extends StatelessWidget {
  const TagList({required this.tags, super.key});

  final List<Tag> tags;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: OrbitSpacing.xs,
      runSpacing: OrbitSpacing.xs,
      children: [
        for (final tag in tags)
          Chip(label: Text(tag.label), visualDensity: VisualDensity.compact),
      ],
    );
  }
}
