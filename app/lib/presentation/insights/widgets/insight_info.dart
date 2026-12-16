import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/orbit_sheet.dart';

/// What an insight means, in a sheet: opened from its ⓘ (Stage 09 9e).
Future<void> showInsightInfo(
  BuildContext context, {
  required String title,
  required String body,
}) => OrbitSheet.show<void>(
  context: context,
  builder: (context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      OrbitSpacing.screen,
      0,
      OrbitSpacing.screen,
      OrbitSpacing.xl,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: context.text.titleMedium),
        const SizedBox(height: OrbitSpacing.sm),
        Text(body, style: context.text.bodyMedium),
      ],
    ),
  ),
);

/// A small ⓘ that opens [showInsightInfo].
class InsightInfoButton extends StatelessWidget {
  const InsightInfoButton({required this.title, required this.body, super.key});

  final String title;
  final String body;

  static const double _size = 18;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'What’s this?',
      visualDensity: VisualDensity.compact,
      iconSize: _size,
      color: context.colors.textSecondary,
      icon: const Icon(Icons.info_outline),
      onPressed: () => showInsightInfo(context, title: title, body: body),
    );
  }
}

/// Explanations shared by several cards.
abstract final class InsightInfoTexts {
  static const String earlySignTitle = 'Early sign';
  static const String earlySign =
      'Shown, but based on only a few records. The dots fill as more come '
      'in; once they’re full it’s a finding you can lean on. Either way it '
      'says what happened, not what caused it.';
}
