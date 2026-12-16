import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// What was answered to "Sync with the PC?".
enum SyncAskAnswer {
  notNow,
  sync,

  /// Sync, and from now on without asking (vault: D042).
  always,
}

/// Asks before syncing with [pcName] on open, offering to stop asking.
Future<SyncAskAnswer> showSyncAskDialog(
  BuildContext context, {
  required String pcName,
}) async =>
    await showDialog<SyncAskAnswer>(
      context: context,
      builder: (_) => _SyncAskDialog(pcName: pcName),
    ) ??
    SyncAskAnswer.notNow;

/// Stateful for the checkbox.
class _SyncAskDialog extends StatefulWidget {
  const _SyncAskDialog({required this.pcName});

  final String pcName;

  @override
  State<_SyncAskDialog> createState() => _SyncAskDialogState();
}

class _SyncAskDialogState extends State<_SyncAskDialog> {
  bool _always = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Sync with ${widget.pcName}?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Brings this phone and your PC up to date. Both need to be on '
              'the same Wi-Fi, with Orbit open on the PC.',
            ),
            const SizedBox(height: OrbitSpacing.md),
            CheckboxListTile(
              value: _always,
              onChanged: (value) => setState(() => _always = value ?? false),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('Sync automatically from now on'),
              subtitle: Text(
                'Change it any time in Settings → Sync',
                style: context.text.bodySmall,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => context.router.maybePop(SyncAskAnswer.notNow),
          child: const Text('Not now'),
        ),
        TextButton(
          onPressed: () => context.router.maybePop(
            _always ? SyncAskAnswer.always : SyncAskAnswer.sync,
          ),
          child: const Text('Sync'),
        ),
      ],
    );
  }
}
