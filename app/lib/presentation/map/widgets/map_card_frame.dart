import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// The floating card the map shows over its bottom edge, with a close
/// button in its corner.
class MapCardFrame extends StatelessWidget {
  const MapCardFrame({required this.child, required this.onClose, super.key});

  /// Lifts the card off the map so it reads as on top, not part of it.
  static const double _elevation = 6;

  final Widget child;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.surface,
      elevation: _elevation,
      shape: RoundedRectangleBorder(
        borderRadius: OrbitRadii.lgAll,
        side: BorderSide(color: colors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          OrbitSpacing.lg,
          OrbitSpacing.md,
          OrbitSpacing.xs,
          OrbitSpacing.md,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Semantics(container: true, child: child)),
            IconButton(
              tooltip: 'Close',
              icon: const Icon(Icons.close),
              onPressed: onClose,
            ),
          ],
        ),
      ),
    );
  }
}
