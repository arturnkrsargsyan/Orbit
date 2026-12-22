import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit_core/orbit_core.dart';

/// One titled part of a filter sheet.
class FilterSection extends StatelessWidget {
  const FilterSection({required this.title, required this.child, super.key});

  /// Section titles for the person tags a filter offers, in order.
  static const tagKindTitles = {
    TagKind.group: 'Groups',
    TagKind.role: 'Roles',
    TagKind.feeling: 'How you feel',
    TagKind.trait: 'Traits',
    TagKind.habit: 'Interests',
    TagKind.appearance: 'Appearance',
  };

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: OrbitSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: context.text.labelLarge?.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
          const SizedBox(height: OrbitSpacing.sm),
          child,
        ],
      ),
    );
  }
}
