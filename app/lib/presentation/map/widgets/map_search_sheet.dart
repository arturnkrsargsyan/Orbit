import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/orbit_sheet.dart';
import 'package:orbit/presentation/core/ui/widgets/person_avatar.dart';
import 'package:orbit_core/orbit_core.dart';

/// Find someone on the map by name (vault: D037). It's the same search as
/// the list's (D054): it opens with [query] and [onQueryChanged] hears every
/// change, so closing the sheet leaves the matches standing out. Completes
/// with the id of the person picked, or null when closed.
Future<String?> showMapSearchSheet(
  BuildContext context, {
  required List<MapPerson> people,
  required String query,
  required ValueChanged<String> onQueryChanged,
}) => OrbitSheet.show<String>(
  context: context,
  builder: (_) => MapSearchSheet(
    people: people,
    query: query,
    onQueryChanged: onQueryChanged,
  ),
);

class MapSearchSheet extends StatefulWidget {
  const MapSearchSheet({
    required this.people,
    required this.query,
    required this.onQueryChanged,
    super.key,
  });

  final List<MapPerson> people;

  /// What was searched for already, here or on the list.
  final String query;
  final ValueChanged<String> onQueryChanged;

  @override
  State<MapSearchSheet> createState() => _MapSearchSheetState();
}

class _MapSearchSheetState extends State<MapSearchSheet> {
  /// Tall enough for several matches above the keyboard; the sheet still
  /// shows a strip of the map behind it.
  static const double _heightShare = 0.75;

  late final _query = TextEditingController(text: widget.query);

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  /// Anyone with what's typed in their name, ignoring case, as on the list.
  List<MapPerson> get _matches {
    final query = _query.text.trim().toLowerCase();
    final matches = [
      for (final person in widget.people)
        if (person.person.name.toLowerCase().contains(query)) person,
    ]..sort((a, b) => a.person.name.compareTo(b.person.name));
    return matches;
  }

  @override
  Widget build(BuildContext context) {
    final matches = _matches;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * _heightShare,
      child: Padding(
        padding: EdgeInsets.only(bottom: keyboard),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: OrbitSpacing.screen,
              ),
              child: TextField(
                controller: _query,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Find someone on the map',
                  prefixIcon: Icon(Icons.search),
                ),
                textInputAction: TextInputAction.search,
                onChanged: (query) {
                  setState(() {});
                  widget.onQueryChanged(query);
                },
                onSubmitted: (_) {
                  if (matches.isNotEmpty) {
                    Navigator.pop(context, matches.first.id);
                  }
                },
              ),
            ),
            const SizedBox(height: OrbitSpacing.sm),
            Expanded(
              child: matches.isEmpty
                  ? Center(
                      child: Text(
                        'No one called that',
                        style: context.text.bodyMedium?.copyWith(
                          color: context.colors.textSecondary,
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: matches.length,
                      itemBuilder: (context, index) {
                        final person = matches[index];
                        return ListTile(
                          leading: PersonAvatar(
                            name: person.person.name,
                            personId: person.person.id,
                            closeness: person.person.closeness,
                          ),
                          title: Text(person.person.name),
                          onTap: () => Navigator.pop(context, person.id),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
