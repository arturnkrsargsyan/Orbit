import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/developer/sample_options.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/sliding_segments.dart';

/// Developer tool (vault: D018): what sample data to make. Completes with the
/// options, or null when closed without generating.
Future<SampleOptions?> showSampleDataSheet(BuildContext context) =>
    showModalBottomSheet<SampleOptions>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => const _SampleDataSheet(),
    );

/// Stateful only for the options being picked.
class _SampleDataSheet extends StatefulWidget {
  const _SampleDataSheet();

  @override
  State<_SampleDataSheet> createState() => _SampleDataSheetState();
}

class _SampleDataSheetState extends State<_SampleDataSheet> {
  SampleOptions _options = const SampleOptions();

  void _set(SampleOptions options) => setState(() => _options = options);

  @override
  Widget build(BuildContext context) {
    final o = _options;
    final error = Theme.of(context).colorScheme.error;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        OrbitSpacing.screen,
        0,
        OrbitSpacing.screen,
        OrbitSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Sample data', style: context.text.titleLarge),
          const _Label('How far back'),
          SlidingSegments<SampleSpan>(
            segments: const [
              SlidingSegment(value: SampleSpan.month, label: 'Month'),
              SlidingSegment(value: SampleSpan.threeMonths, label: '3 months'),
              SlidingSegment(value: SampleSpan.year, label: 'Year'),
            ],
            selected: o.span,
            onChanged: (span) => _set(o.copyWith(span: span)),
          ),
          const _Label('Mood days'),
          SlidingSegments<SampleMoodDays>(
            segments: const [
              SlidingSegment(value: SampleMoodDays.daily, label: 'Every day'),
              SlidingSegment(value: SampleMoodDays.random, label: 'Random'),
            ],
            selected: o.moodDays,
            onChanged: (days) => _set(o.copyWith(moodDays: days)),
          ),
          _Hint(
            o.moodDays == SampleMoodDays.daily
                ? 'Moods on every day.'
                : 'About one day in three has no moods.',
          ),
          _Label(
            'Moods a day: ${o.minMoodsADay == o.maxMoodsADay ? '${o.minMoodsADay}' : '${o.minMoodsADay} to ${o.maxMoodsADay}'}',
          ),
          RangeSlider(
            values: RangeValues(
              o.minMoodsADay.toDouble(),
              o.maxMoodsADay.toDouble(),
            ),
            min: 1,
            max: SampleOptions.mostMoodsADay.toDouble(),
            divisions: SampleOptions.mostMoodsADay - 1,
            labels: RangeLabels(
              'min ${o.minMoodsADay}',
              'max ${o.maxMoodsADay}',
            ),
            onChanged: (v) => _set(
              o.copyWith(
                minMoodsADay: v.start.round(),
                maxMoodsADay: v.end.round(),
              ),
            ),
          ),
          const _Hint('Each day with moods gets between the two.'),
          _Label('People: ${o.people}'),
          Slider(
            value: o.people.toDouble(),
            min: SampleOptions.fewestPeople.toDouble(),
            max: SampleOptions.mostPeople.toDouble(),
            divisions: SampleOptions.mostPeople - SampleOptions.fewestPeople,
            label: '${o.people}',
            onChanged: (v) => _set(o.copyWith(people: v.round())),
          ),
          _Label('Interactions a week: ${o.interactionsAWeek}'),
          Slider(
            value: o.interactionsAWeek.toDouble(),
            min: 1,
            max: SampleOptions.mostInteractionsAWeek.toDouble(),
            divisions: SampleOptions.mostInteractionsAWeek - 1,
            label: '${o.interactionsAWeek}',
            onChanged: (v) => _set(o.copyWith(interactionsAWeek: v.round())),
          ),
          const _Hint(
            'Also: connections between your people, and plans ahead, open '
            'and ended.',
          ),
          const SizedBox(height: OrbitSpacing.lg),
          Text(
            'Everything you’ve logged is deleted first. Appearance stays.',
            style: context.text.bodyMedium?.copyWith(color: error),
          ),
          const SizedBox(height: OrbitSpacing.md),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(_options),
            child: const Text('Delete all and add sample data'),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        top: OrbitSpacing.lg,
        bottom: OrbitSpacing.sm,
      ),
      child: Text(text, style: context.text.titleSmall),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: OrbitSpacing.xs),
      child: Text(
        text,
        style: context.text.bodySmall?.copyWith(
          color: context.colors.textSecondary,
        ),
      ),
    );
  }
}
