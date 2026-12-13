import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// "‹ March 2027 ›": a year or month, one tap away from its neighbours.
/// Faster than a picker for the usual "next month" or "this year".
class WhenStepper extends StatelessWidget {
  const WhenStepper({
    required this.label,
    required this.onPrevious,
    required this.onNext,
    super.key,
  });

  final String label;

  /// Null when going back would land in the past.
  final VoidCallback? onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: context.colors.border),
        borderRadius: OrbitRadii.mdAll,
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Earlier',
            icon: const Icon(Icons.chevron_left),
            onPressed: onPrevious,
          ),
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: context.text.titleMedium,
            ),
          ),
          IconButton(
            tooltip: 'Later',
            icon: const Icon(Icons.chevron_right),
            onPressed: onNext,
          ),
        ],
      ),
    );
  }
}
