import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/people/utils/relation_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// One connection as its sentence, "Ani is Ben’s sister", with the other
/// person's name standing out. Tapping opens the other person; ⋮ edits or
/// deletes (Stage 06 answers).
class ConnectionRow extends StatelessWidget {
  const ConnectionRow({
    required this.relation,
    required this.from,
    required this.to,
    required this.otherId,
    required this.onOpenOther,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  final Relation relation;
  final Person from;
  final Person to;

  /// Whichever of [from] and [to] isn't this profile's person.
  final String otherId;
  final VoidCallback onOpenOther;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final base = context.text.bodyLarge;
    final other = from.id == otherId ? from : to;
    // The other person's name stands out; archived, it steps back.
    final otherStyle = base?.copyWith(
      fontWeight: FontWeight.w600,
      color: other.isArchived ? colors.textSecondary : colors.accent,
    );
    TextStyle? styleOf(Person person) =>
        person.id == otherId ? otherStyle : base;
    final note = relation.note;
    final label = relation.label;
    final sentence = RelationLabels.sentence(
      from.name,
      to.name,
      label.label,
      mutual: label.mutual,
    );
    final parts = RelationLabels.parts(
      from.name,
      to.name,
      label.label,
      mutual: label.mutual,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Semantics(
            button: true,
            label: [
              sentence,
              if (other.isArchived) '${other.name} is archived',
              ?note,
            ].join('. '),
            hint: 'Open ${other.name}',
            excludeSemantics: true,
            child: InkWell(
              onTap: onOpenOther,
              borderRadius: OrbitRadii.mdAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: OrbitSpacing.xs),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        style: base,
                        children: [
                          TextSpan(text: parts.first, style: styleOf(from)),
                          TextSpan(text: parts.joiner),
                          TextSpan(text: parts.second, style: styleOf(to)),
                          TextSpan(text: parts.rest),
                        ],
                      ),
                    ),
                    if (note != null)
                      Text(
                        note,
                        style: context.text.bodySmall?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        PopupMenuButton<VoidCallback>(
          tooltip: 'Connection options',
          onSelected: (action) => action(),
          itemBuilder: (_) => [
            PopupMenuItem(
              value: onEdit,
              child: const ListTile(
                leading: Icon(Icons.edit_outlined),
                title: Text('Edit'),
              ),
            ),
            PopupMenuItem(
              value: onDelete,
              child: const ListTile(
                leading: Icon(Icons.delete_outline),
                title: Text('Delete'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
