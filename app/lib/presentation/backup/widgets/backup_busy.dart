import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// A spinner with what's happening, while a backup is made or read.
class BackupBusy extends StatelessWidget {
  const BackupBusy(this.label, {super.key});

  final String label;

  static const double _spinnerSize = 20;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: OrbitSpacing.lg),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox.square(
            dimension: _spinnerSize,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: OrbitSpacing.md),
          Flexible(
            child: Text(
              label,
              style: context.text.bodyMedium?.copyWith(
                color: context.colors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
