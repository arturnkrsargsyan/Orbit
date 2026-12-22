import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/layout/readable_width.dart';

/// Save, fixed under a full-screen form where the thumb is, with what went
/// wrong right above it (vault: D052).
///
/// Goes at the end of the page's body, not into the Scaffold's bottom bar:
/// the body ends above the keyboard, the bottom bar hides behind it.
class FormSaveBar extends StatelessWidget {
  const FormSaveBar({required this.onSave, this.error, super.key});

  /// Null while there is nothing to save yet, or a save is running.
  final VoidCallback? onSave;
  final String? error;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(
        top: BorderSide(color: Theme.of(context).dividerTheme.color!),
      ),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: OrbitSpacing.screen,
          vertical: OrbitSpacing.sm,
        ).readable(context),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (error case final message?)
              Padding(
                padding: const EdgeInsets.only(bottom: OrbitSpacing.sm),
                child: Text(
                  message,
                  style: context.text.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
            FilledButton(onPressed: onSave, child: const Text('Save')),
          ],
        ),
      ),
    ),
  );
}
