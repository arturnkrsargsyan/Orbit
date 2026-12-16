import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/backup/widgets/backup_busy.dart';
import 'package:orbit/presentation/backup/widgets/backup_password_field.dart';
import 'package:orbit/presentation/backup/widgets/backup_step.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// Asks for the password of a protected backup.
class ImportPasswordStep extends StatefulWidget {
  const ImportPasswordStep({
    required this.wrongPassword,
    required this.checking,
    required this.onUnlock,
    super.key,
  });

  final bool wrongPassword;
  final bool checking;
  final ValueChanged<String> onUnlock;

  @override
  State<ImportPasswordStep> createState() => _ImportPasswordStepState();
}

class _ImportPasswordStepState extends State<ImportPasswordStep> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _unlock() {
    if (_password.text.isEmpty || widget.checking) return;
    widget.onUnlock(_password.text);
  }

  @override
  Widget build(BuildContext context) {
    return BackupStep(
      icon: Icons.lock_outline,
      title: 'This backup is protected',
      actions: [
        if (widget.checking)
          const BackupBusy('Unlocking…')
        else
          FilledButton(onPressed: _unlock, child: const Text('Open')),
      ],
      children: [
        Text(
          'Type the password it was exported with.',
          style: context.text.bodyMedium?.copyWith(
            color: context.colors.textSecondary,
          ),
        ),
        const SizedBox(height: OrbitSpacing.md),
        BackupPasswordField(
          controller: _password,
          label: 'Password',
          autofocus: true,
          errorText: widget.wrongPassword && !widget.checking
              ? 'That password doesn’t open it'
              : null,
          onSubmitted: (_) => _unlock(),
        ),
      ],
    );
  }
}
