import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/appearance/appearance_holder_cubit.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/section_label.dart';
import 'package:orbit/presentation/theme_preview/widgets/mood_scale_row.dart';
import 'package:orbit/presentation/theme_preview/widgets/preview_graph.dart';
import 'package:orbit/presentation/theme_preview/widgets/preview_person_card.dart';
import 'package:orbit/presentation/theme_preview/widgets/preview_swatches.dart';
import 'package:orbit/presentation/theme_preview/widgets/preview_timeline.dart';
import 'package:orbit_core/orbit_core.dart';

/// Debug-only screen showing the theme on sample UI, for checking colour and
/// type changes on a real phone (vault: D023 Palette picked from a preview
/// screen). The switch changes the whole app's brightness.
@RoutePage()
class ThemePreviewScreen extends StatelessWidget {
  const ThemePreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AppearanceHolderCubit>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Theme preview')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: OrbitSpacing.xxxl),
        children: [
          const SectionLabel('Brightness'),
          _Padded(
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: false, label: Text('Light')),
                ButtonSegment(value: true, label: Text('Dark')),
              ],
              selected: {isDark},
              onSelectionChanged: (s) => cubit.setTheme(
                s.single ? ThemePreference.dark : ThemePreference.light,
              ),
            ),
          ),
          const SectionLabel('Mood scale 1–10'),
          const _Padded(child: MoodScaleRow()),
          const SectionLabel('Today timeline'),
          const _Padded(child: PreviewTimeline()),
          const SectionLabel('Person card'),
          const _Padded(child: PreviewPersonCard()),
          const SectionLabel('Map'),
          const _Padded(child: PreviewGraph()),
          const SectionLabel('Buttons'),
          _Padded(
            child: Wrap(
              spacing: OrbitSpacing.sm,
              runSpacing: OrbitSpacing.sm,
              children: [
                FilledButton(onPressed: () {}, child: const Text('Log mood')),
                OutlinedButton(
                  onPressed: () {},
                  child: const Text('Log interaction'),
                ),
                TextButton(onPressed: () {}, child: const Text('Cancel')),
              ],
            ),
          ),
          const SectionLabel('Text'),
          _Padded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Headline', style: context.text.headlineMedium),
                Text('Title large', style: context.text.titleLarge),
                Text('Title medium', style: context.text.titleMedium),
                Text(
                  'Body text reads like this. What would I do differently '
                  'next time?',
                  style: context.text.bodyLarge,
                ),
                Text(
                  'Secondary text, for times and counts · based on 12 records',
                  style: context.text.bodyMedium?.copyWith(
                    color: context.colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SectionLabel('Colours'),
          const _Padded(child: PreviewSwatches()),
        ],
      ),
    );
  }
}

class _Padded extends StatelessWidget {
  const _Padded({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.screen),
    child: child,
  );
}
