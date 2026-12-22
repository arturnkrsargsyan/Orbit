import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/plans/coming_up.dart';
import 'package:orbit/application/plans/open_plans_watcher/open_plans_watcher_cubit.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/plans/widgets/coming_up_item_tile.dart';
import 'package:orbit_core/orbit_core.dart';

/// "Coming up" on Today: plans still open, then plans and birthdays in the
/// next 30 days (Stage 07 answers). Nothing at all when there's nothing,
/// so a quiet month stays quiet.
class ComingUpSection extends StatelessWidget {
  const ComingUpSection({required this.today, super.key});

  final LocalDate today;

  /// Today is for the day itself; the rest is one tap away.
  static const int shownCount = 4;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<OpenPlansWatcherCubit>().state;
    if (state.status != OpenPlansStatus.success) {
      return const SizedBox.shrink();
    }
    final comingUp = state.comingUp(today);
    final items = comingUp.forToday;
    final total = items.length + comingUp.later.length;
    if (total == 0) return const SizedBox.shrink();
    final shown = items.take(shownCount).toList();
    final colors = context.colors;

    // Spaced below here, not by Today: with nothing to show, no gap.
    return Padding(
      padding: const EdgeInsets.only(bottom: OrbitSpacing.md),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            OrbitSpacing.lg,
            OrbitSpacing.md,
            OrbitSpacing.lg,
            OrbitSpacing.xs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Coming up', style: context.text.titleMedium),
              if (shown.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: OrbitSpacing.sm),
                  child: Text(
                    'Nothing in the next ${ComingUp.window} days',
                    style: context.text.bodyMedium?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              for (final item in shown)
                ComingUpItemTile(
                  item: item,
                  people: state.people,
                  today: today,
                ),
              if (total > shown.length)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => context.router.push(const PlansRoute()),
                    child: Text('See all ($total)'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
