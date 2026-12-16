import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/backup/widgets/backup_step.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// How an import ended: merged with its summary, or a problem with a way to
/// try another file.
class ImportResultStep extends StatelessWidget {
  const ImportResultStep.merged({
    required this.title,
    required this.lines,
    required VoidCallback onDone,
    super.key,
  }) : isProblem = false,
       onPrimary = onDone,
       onClose = null;

  const ImportResultStep.problem({
    required this.title,
    required VoidCallback onPickAnother,
    required VoidCallback this.onClose,
    super.key,
  }) : isProblem = true,
       lines = const [],
       onPrimary = onPickAnother;

  final String title;
  final List<String> lines;
  final bool isProblem;
  final VoidCallback onPrimary;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return BackupStep(
      icon: isProblem ? Icons.error_outline : Icons.check_circle_outline,
      iconColor: isProblem ? Theme.of(context).colorScheme.error : null,
      title: title,
      actions: [
        FilledButton(
          onPressed: onPrimary,
          child: Text(isProblem ? 'Pick another file' : 'Done'),
        ),
        if (onClose case final onClose?)
          TextButton(onPressed: onClose, child: const Text('Close')),
      ],
      children: [
        for (final line in lines)
          Padding(
            padding: const EdgeInsets.only(top: OrbitSpacing.xs),
            child: Text(line, style: context.text.bodyLarge),
          ),
      ],
    );
  }
}
