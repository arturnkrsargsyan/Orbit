import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/map/widgets/map_card_frame.dart';
import 'package:orbit/presentation/people/utils/relation_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// A tapped line's sentence, "Ani is Ben’s sister", and its note (vault:
/// D005 Relations as sentences).
class MapLinkCard extends StatelessWidget {
  const MapLinkCard({
    required this.link,
    required this.from,
    required this.to,
    required this.onClose,
    super.key,
  });

  final Relation link;
  final Person from;
  final Person to;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final base = context.text.bodyLarge;
    final name = base?.copyWith(fontWeight: FontWeight.w600);
    final parts = RelationLabels.parts(
      from.name,
      to.name,
      link.label.label,
      mutual: link.label.mutual,
    );
    final note = link.note;
    return MapCardFrame(
      onClose: onClose,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            label: RelationLabels.sentence(
              from.name,
              to.name,
              link.label.label,
              mutual: link.label.mutual,
            ),
            excludeSemantics: true,
            child: Text.rich(
              TextSpan(
                style: base,
                children: [
                  TextSpan(text: parts.first, style: name),
                  TextSpan(text: parts.joiner),
                  TextSpan(text: parts.second, style: name),
                  TextSpan(text: parts.rest),
                ],
              ),
            ),
          ),
          if (note != null)
            Text(
              note,
              style: context.text.bodySmall?.copyWith(
                color: context.colors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }
}
