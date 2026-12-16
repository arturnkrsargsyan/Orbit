import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// The camera, for the PC's pairing code (vault: D041). Returns the first
/// code's text; what it says is checked by the caller.
@RoutePage()
class PairScanScreen extends StatefulWidget {
  const PairScanScreen({super.key});

  @override
  State<PairScanScreen> createState() => _PairScanScreenState();
}

/// Stateful so only the first code leaves the screen.
class _PairScanScreenState extends State<PairScanScreen> {
  bool _done = false;

  void _onDetect(BarcodeCapture capture) {
    if (_done) return;
    for (final barcode in capture.barcodes) {
      if (barcode.rawValue case final text?) {
        _done = true;
        context.router.maybePop(text);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan the code')),
      body: Column(
        children: [
          Expanded(
            child: MobileScanner(
              onDetect: _onDetect,
              errorBuilder: (context, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(OrbitSpacing.screen),
                  child: Text(
                    'Orbit needs the camera to scan the code. Allow it in '
                    'your phone’s settings, then try again.',
                    textAlign: TextAlign.center,
                    style: context.text.bodyLarge,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(OrbitSpacing.screen),
            child: Text(
              'On your PC, open Orbit → Settings → Sync → Pair a phone.',
              textAlign: TextAlign.center,
              style: context.text.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
