import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/plans/plan_performer/plan_performer_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/interactions/open_interaction_form.dart';
import 'package:orbit/presentation/plans/widgets/delete_plan_dialog.dart';
import 'package:orbit/presentation/plans/widgets/log_plan_dialog.dart';
import 'package:orbit/presentation/plans/widgets/move_plan_sheet.dart';
import 'package:orbit/presentation/plans/widgets/plan_sheet.dart';
import 'package:orbit_core/orbit_core.dart';

enum _PlanAction {
  done,
  move,
  didntHappen,
  log,
  openInteraction,
  reopen,
  edit,
  delete,
}

/// What can be done with [plan], as a sheet, then does it. Open plans:
/// Done · Move date · Didn't happen (Stage 07 answers). Ended ones: log it
/// or open what was logged, reopen. Always: edit and delete.
///
/// [linked] is the interaction logged for it, when known.
Future<void> openPlanActions(
  BuildContext context,
  Plan plan, {
  Interaction? linked,
}) async {
  final isDone = plan.status == PlanStatus.done;
  final hasLink = plan.interactionId != null;
  final action = await showModalBottomSheet<_PlanAction>(
    context: context,
    // As tall as its actions need: a plain sheet stops at 9/16 of the
    // screen, too short for all of them on a small phone.
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) {
      Widget item(_PlanAction action, IconData icon, String label) => ListTile(
        leading: Icon(icon),
        title: Text(label),
        onTap: () => Navigator.of(context).pop(action),
      );
      return SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  OrbitSpacing.lg,
                  0,
                  OrbitSpacing.lg,
                  OrbitSpacing.sm,
                ),
                child: Text(
                  plan.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.titleMedium,
                ),
              ),
              if (plan.isOpen) ...[
                item(_PlanAction.done, Icons.check_circle_outline, 'Done'),
                item(
                  _PlanAction.move,
                  Icons.event_repeat_outlined,
                  'Move date',
                ),
                item(
                  _PlanAction.didntHappen,
                  Icons.remove_circle_outline,
                  'Didn’t happen',
                ),
              ] else ...[
                if (isDone && hasLink && linked != null)
                  item(
                    _PlanAction.openInteraction,
                    Icons.forum_outlined,
                    'Open what you logged',
                  ),
                if (isDone && !hasLink)
                  item(_PlanAction.log, Icons.edit_note, 'Log how it went'),
                item(_PlanAction.reopen, Icons.undo, 'Open again'),
              ],
              item(_PlanAction.edit, Icons.edit_outlined, 'Edit'),
              ListTile(
                leading: Icon(
                  Icons.delete_outline,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(
                  'Delete',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                onTap: () => Navigator.of(context).pop(_PlanAction.delete),
              ),
            ],
          ),
        ),
      );
    },
  );
  if (action == null || !context.mounted) return;

  switch (action) {
    case _PlanAction.done:
      final done = await _change(
        context,
        (performer) => performer.setStatus(plan, PlanStatus.done),
      );
      if (done != null &&
          context.mounted &&
          await showLogPlanDialog(context, title: plan.title) &&
          context.mounted) {
        await logPlan(context, done);
      }
    case _PlanAction.move:
      final when = await showMovePlanSheet(context, plan);
      if (when != null && when != plan.when && context.mounted) {
        await _change(context, (performer) => performer.move(plan, when));
      }
    case _PlanAction.didntHappen:
      await _change(
        context,
        (performer) => performer.setStatus(plan, PlanStatus.didntHappen),
      );
    case _PlanAction.log:
      await logPlan(context, plan);
    case _PlanAction.openInteraction:
      if (linked != null) {
        await openInteractionForm(context, interaction: linked);
      }
    case _PlanAction.reopen:
      await _change(
        context,
        (performer) => performer.setStatus(plan, PlanStatus.open),
      );
    case _PlanAction.edit:
      await showPlanSheet(context, plan: plan);
    case _PlanAction.delete:
      if (await showDeletePlanDialog(context) && context.mounted) {
        await _change(context, (performer) => performer.delete(plan));
      }
  }
}

/// Logs an interaction for a done [plan], with its people picked; saving
/// links the two.
Future<void> logPlan(BuildContext context, Plan plan) =>
    context.router.push(InteractionFormRoute(plan: plan));

/// Runs one change with a cubit of its own: the sheet and snackbar are the
/// whole flow, nothing on the page waits for it. The changed plan, or null
/// when it failed (said in a snackbar) or was deleted.
Future<Plan?> _change(
  BuildContext context,
  Future<void> Function(PlanPerformerCubit) run,
) async {
  final performer = Locator.planPerformerCubit;
  await run(performer);
  final state = performer.state;
  await performer.close();
  final message = state.whenOrNull(
    deleted: () => 'Plan deleted',
    failure: (message) => message,
  );
  if (message != null && context.mounted) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
  return state.whenOrNull(saved: (plan) => plan, statusChanged: (plan) => plan);
}
