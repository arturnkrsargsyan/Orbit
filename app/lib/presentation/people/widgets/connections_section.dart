import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/people/person_relations_watcher/person_relations_watcher_cubit.dart';
import 'package:orbit/application/people/relation_performer/relation_performer_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/people/utils/relation_labels.dart';
import 'package:orbit/presentation/people/widgets/connection_row.dart';
import 'package:orbit/presentation/people/widgets/delete_connection_dialog.dart';
import 'package:orbit/presentation/people/widgets/person_section.dart';
import 'package:orbit/presentation/people/widgets/relation_sheet.dart';
import 'package:orbit_core/orbit_core.dart';

/// How this person is connected to your other people, as sentences, with
/// "Add connection".
class ConnectionsSection extends StatelessWidget {
  const ConnectionsSection({required this.person, super.key});

  final Person person;

  /// Delete uses a cubit of its own: the dialog and snackbar are the whole
  /// flow, nothing on the page waits for it.
  static Future<void> _delete(
    BuildContext context,
    Relation relation,
    String sentence,
  ) async {
    if (!await showDeleteConnectionDialog(context, sentence: sentence)) return;
    final performer = Locator.relationPerformerCubit;
    await performer.delete(relation.id);
    final message = performer.state.maybeWhen(
      deleted: () => 'Connection deleted',
      failure: (message) => message,
      orElse: () => null,
    );
    await performer.close();
    if (message != null && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PersonRelationsWatcherCubit>().state;
    if (state.status != PersonRelationsStatus.success) {
      return const SizedBox.shrink();
    }
    final relations = state.visibleFor(person.id);

    return PersonSection(
      title: 'Connections',
      children: [
        if (relations.isEmpty)
          Text(
            'How ${person.name} is connected to your other people, like '
            '“${RelationLabels.sentence(person.name, 'Ben', 'sister')}”.',
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
        for (final relation in relations)
          Builder(
            builder: (context) {
              final from = state.people[relation.fromPersonId]!;
              final to = state.people[relation.toPersonId]!;
              final otherId = from.id == person.id ? to.id : from.id;
              return ConnectionRow(
                relation: relation,
                from: from,
                to: to,
                otherId: otherId,
                onOpenOther: () =>
                    context.router.push(PersonRoute(personId: otherId)),
                onEdit: () => showRelationSheet(
                  context,
                  person: person,
                  relation: relation,
                ),
                onDelete: () => _delete(
                  context,
                  relation,
                  RelationLabels.sentence(
                    from.name,
                    to.name,
                    relation.label.label,
                  ),
                ),
              );
            },
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => showRelationSheet(context, person: person),
            icon: const Icon(Icons.add),
            label: const Text('Add connection'),
          ),
        ),
      ],
    );
  }
}
