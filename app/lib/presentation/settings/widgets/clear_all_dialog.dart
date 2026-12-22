import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// Asks before deleting everything, firmly: the word must be typed, so it
/// can't happen by a stray tap (vault: D038). [backupLine] says how recent
/// the last backup is; with [hasPairedDevices], that sync brings the data
/// back (vault: D040). With [forSampleData], the same check before
/// sample data replaces everything. Completes with true to go ahead.
Future<bool> showClearAllDialog(
  BuildContext context, {
  required String backupLine,
  bool hasPairedDevices = false,
  bool forSampleData = false,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => _ClearAllDialog(
      backupLine: backupLine,
      hasPairedDevices: hasPairedDevices,
      forSampleData: forSampleData,
    ),
  );
  return confirmed ?? false;
}

/// Stateful for the typed word.
class _ClearAllDialog extends StatefulWidget {
  const _ClearAllDialog({
    required this.backupLine,
    required this.hasPairedDevices,
    required this.forSampleData,
  });

  final String backupLine;
  final bool hasPairedDevices;
  final bool forSampleData;

  @override
  State<_ClearAllDialog> createState() => _ClearAllDialogState();
}

class _ClearAllDialogState extends State<_ClearAllDialog> {
  /// What has to be typed to clear.
  static const String _word = 'delete';

  final _typed = TextEditingController();

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  bool get _confirmed => _typed.text.trim().toLowerCase() == _word;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final sample = widget.forSampleData;
    return AlertDialog(
      title: Text(
        sample ? 'Replace everything with sample data?' : 'Clear all data?',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              sample
                  ? 'Every mood, person, interaction, connection and plan on '
                        'this device will be deleted and made-up ones put in '
                        'their place. This can’t be undone. Your appearance '
                        'settings stay.'
                  : 'Every mood, person, interaction, connection and plan on '
                        'this device will be deleted. This can’t be undone. '
                        'Your appearance settings stay.',
            ),
            const SizedBox(height: OrbitSpacing.md),
            Text('${widget.backupLine}.'),
            if (widget.hasPairedDevices) ...[
              const SizedBox(height: OrbitSpacing.md),
              // Sample rows sync like real ones: they'd land on the other
              // device and mix with the data it sends back.
              Text(
                sample
                    ? 'On the next sync, your paired devices would get the '
                          'sample data and send your real data back, mixed '
                          'in. Forget them first if you don’t want that.'
                    : 'Your paired devices will send their data back on the '
                          'next sync.',
              ),
            ],
            const SizedBox(height: OrbitSpacing.lg),
            TextField(
              controller: _typed,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(
                labelText: 'Type “$_word” to confirm',
              ),
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: scheme.error,
            foregroundColor: scheme.onError,
          ),
          onPressed: _confirmed ? () => Navigator.of(context).pop(true) : null,
          child: Text(sample ? 'Replace' : 'Clear all'),
        ),
      ],
    );
  }
}
