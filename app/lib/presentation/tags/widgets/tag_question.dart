import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/tags/utils/tag_kind_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// On top of a kind's list: the question its tags answer, so a word lands
/// in the right kind.
class TagQuestion extends StatelessWidget {
  const TagQuestion(this.kind, {super.key});

  final TagKind kind;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      OrbitSpacing.screen,
      OrbitSpacing.sm,
      OrbitSpacing.screen,
      OrbitSpacing.md,
    ),
    child: Text(
      TagKindLabels.question(kind),
      style: context.text.bodyLarge?.copyWith(
        color: context.colors.textSecondary,
      ),
    ),
  );
}
