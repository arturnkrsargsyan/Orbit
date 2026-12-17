import 'package:material_ui/material_ui.dart';

/// A yes button and "Not now", under the pages that offer something.
class WelcomeOfferButtons extends StatelessWidget {
  const WelcomeOfferButtons({
    required this.label,
    required this.onYes,
    required this.onNotNow,
    super.key,
  });

  final String label;

  /// Null greys the yes button out.
  final VoidCallback? onYes;
  final VoidCallback onNotNow;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FilledButton(onPressed: onYes, child: Text(label)),
      TextButton(onPressed: onNotNow, child: const Text('Not now')),
    ],
  );
}
