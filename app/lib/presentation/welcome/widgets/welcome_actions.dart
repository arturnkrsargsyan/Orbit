import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/welcome/widgets/welcome_step.dart';

/// The buttons under each welcome page.
class WelcomeActions extends StatelessWidget {
  const WelcomeActions({
    required this.step,
    required this.canPin,
    required this.anyReminderChosen,
    required this.onNext,
    required this.onAddWidget,
    required this.onTurnOnReminders,
    required this.onLogMood,
    required this.onAddSomeone,
    required this.onClose,
    super.key,
  });

  final WelcomeStep step;

  /// False where the widget is added by hand: only Next then.
  final bool canPin;

  /// Nothing ticked: nothing to turn on.
  final bool anyReminderChosen;
  final VoidCallback onNext;
  final VoidCallback onAddWidget;
  final VoidCallback onTurnOnReminders;
  final VoidCallback onLogMood;
  final VoidCallback onAddSomeone;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: Durations.medium2,
    child: switch (step) {
      WelcomeStep.widget when canPin => _offer('Add widget', onAddWidget),
      WelcomeStep.reminders => _offer(
        'Turn on reminders',
        anyReminderChosen ? onTurnOnReminders : null,
      ),
      WelcomeStep.start => Column(
        key: const ValueKey('start'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton(
            onPressed: onLogMood,
            child: const Text('Log your first mood'),
          ),
          const SizedBox(height: OrbitSpacing.sm),
          OutlinedButton(
            onPressed: onAddSomeone,
            child: const Text('Add someone'),
          ),
          TextButton(onPressed: onClose, child: const Text('Just look around')),
        ],
      ),
      _ => SizedBox(
        key: const ValueKey('next'),
        width: double.infinity,
        child: FilledButton(onPressed: onNext, child: const Text('Next')),
      ),
    },
  );

  /// Yes, or "Not now" to the next page.
  Widget _offer(String label, VoidCallback? onYes) => Column(
    key: ValueKey(step),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FilledButton(onPressed: onYes, child: Text(label)),
      TextButton(onPressed: onNext, child: const Text('Not now')),
    ],
  );
}
