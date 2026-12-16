import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// A person's name beside the mouse, over their dot on the Map (D039).
class MapHoverName extends StatelessWidget {
  const MapHoverName({required this.name, super.key});

  final String name;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: OrbitRadii.pillAll,
        border: Border.all(color: colors.border),
        boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 8)],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: OrbitSpacing.md,
          vertical: OrbitSpacing.xs,
        ),
        child: Text(
          name,
          style: context.text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
