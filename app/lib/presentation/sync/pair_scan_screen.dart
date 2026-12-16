import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/sync/widgets/scan_frame.dart';
import 'package:orbit_core/orbit_core.dart';

/// The camera, for the PC's pairing code (vault: D041). Codes that aren't
/// Orbit's are turned away here, so the phone keeps looking; the first
/// pairing code found is returned as text.
@RoutePage()
class PairScanScreen extends StatefulWidget {
  const PairScanScreen({super.key});

  @override
  State<PairScanScreen> createState() => _PairScanScreenState();
}

/// Stateful for what the frame shows and so only one code leaves.
class _PairScanScreenState extends State<PairScanScreen> {
  /// Long enough to see the check before the screen closes.
  static const Duration _showFound = Duration(milliseconds: 700);

  /// How long the red frame and its words stay after another code.
  static const Duration _showWrong = Duration(seconds: 2);

  ScanStatus _status = ScanStatus.searching;
  Timer? _back;

  void _onDetect(BarcodeCapture capture) {
    if (_status == ScanStatus.found) return;
    final texts = [for (final barcode in capture.barcodes) ?barcode.rawValue];
    if (texts.isEmpty) return;
    final code = texts
        .where((t) => PairingCode.tryParse(t) != null)
        .firstOrNull;
    if (code == null) {
      _say(ScanStatus.wrong);
      _back?.cancel();
      _back = Timer(_showWrong, () => _say(ScanStatus.searching));
      return;
    }
    _back?.cancel();
    _say(ScanStatus.found);
    unawaited(HapticFeedback.mediumImpact());
    _back = Timer(_showFound, () {
      if (mounted) unawaited(context.router.maybePop(code));
    });
  }

  void _say(ScanStatus status) {
    if (mounted && status != _status) setState(() => _status = status);
  }

  @override
  void dispose() {
    _back?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // The camera picture is dark whatever the theme.
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Scan the code'),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            onDetect: _onDetect,
            placeholderBuilder: (_) => const _StartingCamera(),
            errorBuilder: (_, _) => const _NoCamera(),
          ),
          IgnorePointer(child: ScanFrame(status: _status)),
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              minimum: const EdgeInsets.all(OrbitSpacing.screen),
              child: _ScanHint(status: _status),
            ),
          ),
        ],
      ),
    );
  }
}

/// What to do, or what just happened, under the window.
class _ScanHint extends StatelessWidget {
  const _ScanHint({required this.status});

  final ScanStatus status;

  /// Swapping the words: quick, so it keeps up with the frame.
  static const Duration _swap = Duration(milliseconds: 200);

  @override
  Widget build(BuildContext context) {
    final text = switch (status) {
      ScanStatus.searching =>
        'On your PC, open Orbit → Settings → Sync → Pair a phone, and '
            'point the camera at the code.',
      ScanStatus.found => 'Code found',
      ScanStatus.wrong =>
        'That isn’t an Orbit code. Scan the one Orbit shows on your PC.',
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: OrbitRadii.lgAll,
      ),
      child: Padding(
        padding: const EdgeInsets.all(OrbitSpacing.lg),
        child: AnimatedSwitcher(
          duration: _swap,
          child: Text(
            text,
            key: ValueKey(status),
            textAlign: TextAlign.center,
            style: context.text.bodyMedium?.copyWith(color: Colors.white),
          ),
        ),
      ),
    );
  }
}

/// While the camera starts.
class _StartingCamera extends StatelessWidget {
  const _StartingCamera();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: Colors.white),
          const SizedBox(height: OrbitSpacing.lg),
          Text(
            'Starting the camera…',
            style: context.text.bodyMedium?.copyWith(color: Colors.white),
          ),
        ],
      ),
    );
  }
}

/// No camera, or no permission for it.
class _NoCamera extends StatelessWidget {
  const _NoCamera();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(OrbitSpacing.screen),
        child: Text(
          'Orbit needs the camera to scan the code. Allow it in your '
          'phone’s settings, then try again.',
          textAlign: TextAlign.center,
          style: context.text.bodyLarge?.copyWith(color: Colors.white),
        ),
      ),
    );
  }
}
