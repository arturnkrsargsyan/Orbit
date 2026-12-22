import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/people/widgets/person_section.dart';
import 'package:orbit_core/orbit_core.dart';

/// What someone looks like, closed until tapped (vault: D058): for the day
/// you need it, not for every visit.
///
/// Stateful for being open, which belongs to this visit: next time it's
/// closed again.
class AppearanceSection extends StatefulWidget {
  const AppearanceSection({required this.tags, super.key});

  final List<Tag> tags;

  @override
  State<AppearanceSection> createState() => _AppearanceSectionState();
}

class _AppearanceSectionState extends State<AppearanceSection> {
  bool _isOpen = false;

  static const _duration = Duration(milliseconds: 200);

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: AnimatedSize(
        duration: _duration,
        alignment: Alignment.topCenter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              button: true,
              expanded: _isOpen,
              child: InkWell(
                onTap: () => setState(() => _isOpen = !_isOpen),
                child: Padding(
                  padding: const EdgeInsets.all(OrbitSpacing.lg),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Appearance',
                          style: context.text.titleMedium,
                        ),
                      ),
                      Icon(
                        _isOpen ? Icons.expand_less : Icons.expand_more,
                        color: context.colors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_isOpen)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  OrbitSpacing.lg,
                  0,
                  OrbitSpacing.lg,
                  OrbitSpacing.lg,
                ),
                child: TagList(tags: widget.tags),
              ),
          ],
        ),
      ),
    );
  }
}
