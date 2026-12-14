import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/person_avatar.dart';
import 'package:orbit_core/orbit_core.dart';

/// Find someone on the map by name (vault: D037). Completes with their id,
/// or null when closed.
Future<String?> showMapSearchSheet(
  BuildContext context,
  List<MapPerson> people,
) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => MapSearchSheet(people: people),
);

class MapSearchSheet extends StatefulWidget {
  const MapSearchSheet({required this.people, super.key});

  final List<MapPerson> people;

  @override
  State<MapSearchSheet> createState() => _MapSearchSheetState();
}

class _MapSearchSheetState extends State<MapSearchSheet> {
  /// Tall enough for several matches above the keyboard; the sheet still
  /// shows a strip of the map behind it.
  static const double _heightShare = 0.75;

  String _query = '';

  /// Anyone with a word starting with what's typed, ignoring case:
  /// "be" finds "Ben Hart" and "Anna Bell".
  List<MapPerson> get _matches {
    final query = _query.trim().toLowerCase();
    final matches = [
      for (final person in widget.people)
        if (query.isEmpty ||
            person.person.name
                .toLowerCase()
                .split(RegExp(r'\s+'))
                .any((word) => word.startsWith(query)))
          person,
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
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Find someone on the map',
                  prefixIcon: Icon(Icons.search),
                ),
                textInputAction: TextInputAction.search,
                onChanged: (query) => setState(() => _query = query),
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
