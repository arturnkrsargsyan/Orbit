import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/interactions/people_picker_watcher/people_picker_watcher_cubit.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/person_avatar.dart';
import 'package:orbit_core/orbit_core.dart';

/// The inside of a "pick people" sheet: a search field, everyone matching,
/// and "Add “name”" when nobody is called that yet (details can come
/// later). Archived people are found by search; picking one doesn't restore
/// them. Used for an interaction's people (several) and for the other side
/// of a connection (one).
///
/// Reads [PeoplePickerWatcherCubit]; what a tap or an add does is the
/// caller's.
class PeopleSearchPanel extends StatefulWidget {
  const PeopleSearchPanel({
    required this.pickedIds,
    required this.onTap,
    required this.onAdd,
    this.multiple = true,
    this.hiddenIds = const {},
    this.footer,
    super.key,
  });

  final Set<String> pickedIds;
  final ValueChanged<Person> onTap;

  /// Adds someone called [name]; false if they couldn't be saved.
  final Future<bool> Function(String name) onAdd;

  /// Checkboxes for several picks; plain rows for one.
  final bool multiple;

  /// Not offered, e.g. the person whose profile this is.
  final Set<String> hiddenIds;
  final Widget? footer;

  @override
  State<PeopleSearchPanel> createState() => _PeopleSearchPanelState();
}

/// Stateful for the search text and the "adding…" moment: both belong to
/// this sheet only.
class _PeopleSearchPanelState extends State<PeopleSearchPanel> {
  /// Most of the screen: a long list needs room, and the top stays visible
  /// as a reminder of what is underneath.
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
    final ok = await widget.onAdd(name);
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
    final query = _query.text.trim();
    final found = [
      for (final person in picker.search(query))
        if (!widget.hiddenIds.contains(person.id)) person,
    ];
    final canAdd = query.isNotEmpty && !picker.hasName(query);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final footer = widget.footer;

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
                    _PersonOption(
                      person: person,
                      picked: widget.pickedIds.contains(person.id),
                      multiple: widget.multiple,
                      avatarSize: _avatarSize,
                      onTap: () => widget.onTap(person),
                    ),
                ],
              ),
            ),
            ?footer,
          ],
        ),
      ),
    );
  }
}

class _PersonOption extends StatelessWidget {
  const _PersonOption({
    required this.person,
    required this.picked,
    required this.multiple,
    required this.avatarSize,
    required this.onTap,
  });

  final Person person;
  final bool picked;
  final bool multiple;
  final double avatarSize;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final avatar = PersonAvatar(
      name: person.name,
      personId: person.id,
      closeness: person.closeness,
      size: avatarSize,
    );
    final subtitle = person.isArchived ? const Text('Archived') : null;
    if (multiple) {
      return CheckboxListTile(
        value: picked,
        onChanged: (_) => onTap(),
        secondary: avatar,
        title: Text(person.name),
        subtitle: subtitle,
      );
    }
    return ListTile(
      leading: avatar,
      title: Text(person.name),
      subtitle: subtitle,
      selected: picked,
      trailing: picked ? const Icon(Icons.check) : null,
      onTap: onTap,
    );
  }
}
