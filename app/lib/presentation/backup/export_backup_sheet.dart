import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/backup/backup_export_performer/backup_export_performer_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/backup/widgets/backup_busy.dart';
import 'package:orbit/presentation/backup/widgets/backup_note.dart';
import 'package:orbit/presentation/backup/widgets/backup_password_field.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// Export everything to one `.orbit` file, protected with a password by
/// default (vault: D007, D038).
Future<void> showExportBackupSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => BlocProvider(
        create: (_) => Locator.backupExportPerformerCubit,
        child: const _ExportBackupSheet(),
      ),
    );

/// Stateful for the password switch and fields.
class _ExportBackupSheet extends StatefulWidget {
  const _ExportBackupSheet();

  @override
  State<_ExportBackupSheet> createState() => _ExportBackupSheetState();
}

class _ExportBackupSheetState extends State<_ExportBackupSheet> {
  final _password = TextEditingController();
  final _repeat = TextEditingController();
  bool _protect = true;

  /// Errors show only after the first try, not while still typing.
  bool _tried = false;

  @override
  void dispose() {
    _password.dispose();
    _repeat.dispose();
    super.dispose();
  }

  String? get _passwordError =>
      _password.text.isEmpty ? 'Type a password' : null;

  String? get _repeatError =>
      _repeat.text != _password.text ? 'The passwords don’t match' : null;

  bool get _isValid =>
      !_protect || (_passwordError == null && _repeatError == null);

  void _export(BackupDestination to, BuildContext button) {
    setState(() => _tried = true);
    if (!_isValid) return;
    FocusScope.of(context).unfocus();
    final box = button.findRenderObject() as RenderBox?;
    unawaited(
      context.read<BackupExportPerformerCubit>().export(
        to: to,
        password: _protect ? _password.text : null,
        origin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

  void _onState(BuildContext context, BackupExportPerformerState state) {
    final destination = state.whenOrNull(done: (to) => to);
    if (destination == null) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            destination == BackupDestination.share
                ? 'Backup shared'
                : 'Backup saved',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final canShare = Locator.backupFiles.canShare;
    return BlocConsumer<BackupExportPerformerCubit, BackupExportPerformerState>(
      listener: _onState,
      builder: (context, state) {
        final isBusy = state.maybeWhen(
          inProgress: () => true,
          orElse: () => false,
        );
        final failed = state.maybeWhen(
          failure: () => true,
          orElse: () => false,
        );
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            OrbitSpacing.screen,
            0,
            OrbitSpacing.screen,
            OrbitSpacing.xl + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Export a backup', style: context.text.titleLarge),
              const SizedBox(height: OrbitSpacing.xs),
              Text(
                'Everything you’ve logged, in one file. Keep it somewhere '
                'safe: your Drive, a chat with yourself, another device.',
                style: context.text.bodyMedium?.copyWith(
                  color: context.colors.textSecondary,
                ),
              ),
              const SizedBox(height: OrbitSpacing.sm),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Protect with password'),
                subtitle: const Text('The file holds your private notes'),
                value: _protect,
                onChanged: isBusy
                    ? null
                    : (value) => setState(() => _protect = value),
              ),
              if (_protect) ...[
                BackupPasswordField(
                  controller: _password,
                  label: 'Password',
                  textInputAction: TextInputAction.next,
                  errorText: _tried ? _passwordError : null,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: OrbitSpacing.md),
                BackupPasswordField(
                  controller: _repeat,
                  label: 'Password again',
                  errorText: _tried ? _repeatError : null,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: OrbitSpacing.md),
                const BackupNote(
                  icon: Icons.key_outlined,
                  isWarning: true,
                  text:
                      'Orbit keeps this password nowhere. Forget it, and '
                      'this backup can’t be opened.',
                ),
              ] else
                const BackupNote(
                  icon: Icons.lock_open_outlined,
                  isWarning: true,
                  text: 'Anyone who gets the file can read everything in it.',
                ),
              if (failed) ...[
                const SizedBox(height: OrbitSpacing.md),
                Text(
                  'Couldn’t make the backup. Please try again.',
                  style: context.text.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ],
              const SizedBox(height: OrbitSpacing.lg),
              if (isBusy)
                BackupBusy(
                  _protect
                      ? 'Locking it with your password…'
                      : 'Making the backup…',
                )
              else if (canShare) ...[
                Builder(
                  builder: (button) => FilledButton.icon(
                    icon: const Icon(Icons.ios_share),
                    label: const Text('Share'),
                    onPressed: () => _export(BackupDestination.share, button),
                  ),
                ),
                const SizedBox(height: OrbitSpacing.sm),
                Builder(
                  builder: (button) => OutlinedButton.icon(
                    icon: const Icon(Icons.save_alt),
                    label: const Text('Save to files'),
                    onPressed: () => _export(BackupDestination.save, button),
                  ),
                ),
              ] else
                Builder(
                  builder: (button) => FilledButton.icon(
                    icon: const Icon(Icons.save_alt),
                    label: const Text('Save'),
                    onPressed: () => _export(BackupDestination.save, button),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
