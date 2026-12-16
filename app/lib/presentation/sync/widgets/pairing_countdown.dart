import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';

/// "Works for 4:32" under the QR; once it runs out, a button for a new code.
class PairingCountdown extends StatefulWidget {
  const PairingCountdown({
    required this.expiresAt,
    required this.onNewCode,
    super.key,
  });

  final DateTime expiresAt;
  final VoidCallback onNewCode;

  @override
  State<PairingCountdown> createState() => _PairingCountdownState();
}

/// Stateful for the ticking timer.
class _PairingCountdownState extends State<PairingCountdown> {
  late final Timer _tick;
  late Duration _left = _remaining();

  Duration _remaining() => widget.expiresAt.difference(Locator.clock.nowUtc());

  @override
  void initState() {
    super.initState();
    // Redraws only when the shown second changes.
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      final left = _remaining();
      if (left.inSeconds != _left.inSeconds) setState(() => _left = left);
    });
  }

  @override
  void didUpdateWidget(PairingCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    _left = _remaining();
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = _left;
    if (left <= Duration.zero) {
      return FilledButton.tonal(
        onPressed: widget.onNewCode,
        child: const Text('New code'),
      );
    }
    final seconds = (left.inSeconds % 60).toString().padLeft(2, '0');
    return Text(
      'Works for ${left.inMinutes}:$seconds',
      style: context.text.bodyMedium?.copyWith(
        color: context.colors.textSecondary,
      ),
    );
  }
}
