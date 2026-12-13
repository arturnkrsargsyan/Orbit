import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/interactions/interaction_form_holder/interaction_form_holder_cubit.dart';
import 'package:orbit/application/interactions/people_picker_watcher/people_picker_watcher_cubit.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/person_avatar.dart';

/// Everyone, searchable, with several picks at once. Typing a name nobody
/// has offers to add them on the spot with just that name (Stage 05
/// answers). Archived people are found by search; picking one doesn't
/// restore them.
///
/// Uses the form's own cubits, so picks show on the form straight away.
Future<void> showPeopleSearchSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: context.read<PeoplePickerWatcherCubit>()),
          BlocProvider.value(value: context.read<InteractionFormHolderCubit>()),
        ],
        child: const _PeopleSearchSheet(),
      ),
    );

/// Stateful for the search text and the "adding…" moment: both belong to
/// this sheet only.
class _PeopleSearchSheet extends StatefulWidget {
  const _PeopleSearchSheet();

  @override
  State<_PeopleSearchSheet> createState() => _PeopleSearchSheetState();
}

class _PeopleSearchSheetState extends State<_PeopleSearchSheet> {
  /// Most of the screen: a long list needs room, and the top stays visible
  /// as a reminder that the form is underneath.
  static const double _heightShare = 0.85;

  static const double _avatarSize = 40;

  final _query = TextEditingController();
  bool _adding = false;
  String? _addError;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _add(String name) async {
    setState(() {
      _adding = true;
      _addError = null;
    });
    final ok = await context.read<InteractionFormHolderCubit>().addPerson(name);
    if (!mounted) return;
    setState(() {
      _adding = false;
      if (ok) {
        _query.clear();
      } else {
        _addError = 'Couldn’t add them. Please try again.';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final picker = context.watch<PeoplePickerWatcherCubit>().state;
    final picked = context.select<InteractionFormHolderCubit, Set<String>>(
      (cubit) => cubit.state.participantIds,
    );
    final form = context.read<InteractionFormHolderCubit>();
    final query = _query.text.trim();
    final found = picker.search(query);
    final canAdd = query.isNotEmpty && !picker.hasName(query);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * _heightShare - keyboard,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: OrbitSpacing.screen,
              ),
              child: TextField(
                controller: _query,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) => setState(() => _addError = null),
                decoration: const InputDecoration(
                  hintText: 'Search or add a name',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            const SizedBox(height: OrbitSpacing.sm),
            Expanded(
              child: ListView(
                children: [
                  if (canAdd)
                    ListTile(
                      leading: const Icon(Icons.person_add_outlined),
                      title: Text('Add “$query”'),
                      subtitle: Text(_addError ?? 'Details can come later'),
                      enabled: !_adding,
                      onTap: () => _add(query),
                    ),
                  if (found.isEmpty && !canAdd)
                    Padding(
                      padding: const EdgeInsets.all(OrbitSpacing.screen),
                      child: Text(
                        'Type a name to add someone.',
                        style: context.text.bodyMedium?.copyWith(
                          color: context.colors.textSecondary,
                        ),
                      ),
                    ),
                  for (final person in found)
                    CheckboxListTile(
                      value: picked.contains(person.id),
                      onChanged: (_) => form.togglePerson(person.id),
                      secondary: PersonAvatar(
                        name: person.name,
                        closeness: person.closeness,
                        size: _avatarSize,
                      ),
                      title: Text(person.name),
                      subtitle: person.isArchived
                          ? const Text('Archived')
                          : null,
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(OrbitSpacing.screen),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    picked.isEmpty ? 'Done' : 'Done · ${picked.length} picked',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
