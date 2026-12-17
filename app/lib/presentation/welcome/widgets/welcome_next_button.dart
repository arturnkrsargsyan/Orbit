import 'package:material_ui/material_ui.dart';

/// "Next", full width, under the pages that only tell something.
class WelcomeNextButton extends StatelessWidget {
  const WelcomeNextButton({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton(onPressed: onPressed, child: const Text('Next')),
  );
}
