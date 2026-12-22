import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/orbit_page_header.dart';
import 'package:orbit/presentation/people/widgets/people_view_switch.dart';

/// "People" with the Map | List switch. The same row in both views, so
/// nothing jumps when you switch; laid out like the other tabs' headers, so
/// switching tabs doesn't move the title either.
class PeopleHeader extends StatelessWidget {
  const PeopleHeader({
    required this.view,
    required this.onViewChanged,
    super.key,
  });

  static const double height = OrbitPageHeader.compactHeight;

  final PeopleView view;
  final ValueChanged<PeopleView> onViewChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Padding(
        padding: const EdgeInsets.only(
          left: OrbitSpacing.screen,
          right: OrbitSpacing.lg,
        ),
        child: Row(
          children: [
            Expanded(
              // Only words: over the map, drags on them still move it.
              child: IgnorePointer(
                child: Semantics(
                  // An item of its own, or a card's words over the map would
                  // be read as part of the title.
                  container: true,
                  header: true,
                  child: Text(
                    'People',
                    style: context.text.headlineMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
            const SizedBox(width: OrbitSpacing.sm),
            PeopleViewSwitch(view: view, onChanged: onViewChanged),
          ],
        ),
      ),
    );
  }
}
