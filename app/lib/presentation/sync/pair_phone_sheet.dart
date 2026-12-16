import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/sync/pairing_holder/pairing_holder_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/orbit_sheet.dart';
import 'package:orbit/presentation/sync/widgets/pairing_countdown.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// The PC's QR code for pairing a phone (vault: D041). Returns the phone's
/// name once it paired, null if closed first.
Future<String?> showPairPhoneSheet(BuildContext context) =>
    OrbitSheet.show<String>(
      context: context,
      builder: (_) => BlocProvider(
        create: (_) => Locator.pairingHolderCubit..open(),
        child: const _PairPhoneSheet(),
      ),
    );

class _PairPhoneSheet extends StatelessWidget {
  const _PairPhoneSheet();

  /// Big enough for a phone camera at arm's length.
  static const double _qrSize = 240;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PairingHolderCubit, PairingHolderState>(
      listener: (context, state) => state.whenOrNull<void>(
        paired: (phone) => unawaited(context.router.maybePop(phone)),
      ),
      builder: (context, state) => Padding(
        padding: const EdgeInsets.fromLTRB(
          OrbitSpacing.screen,
          0,
          OrbitSpacing.screen,
          OrbitSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Pair a phone', style: context.text.titleLarge),
            const SizedBox(height: OrbitSpacing.sm),
            Text(
              'On your phone, open Orbit → Settings → Sync → Pair with your '
              'PC, and scan this code. Both need to be on the same Wi-Fi.',
              textAlign: TextAlign.center,
              style: context.text.bodyMedium,
            ),
            // Listening for the phone is what makes Windows ask (D041).
            if (defaultTargetPlatform == TargetPlatform.windows) ...[
              const SizedBox(height: OrbitSpacing.sm),
              Text(
                'If Windows asks, allow Orbit on private networks.',
                textAlign: TextAlign.center,
                style: context.text.bodySmall,
              ),
            ],
            const SizedBox(height: OrbitSpacing.lg),
            SizedBox.square(
              dimension: _qrSize,
              child: state.maybeWhen(
                ready: (code, _) => DecoratedBox(
                  // Dark on white in either theme: cameras read it best.
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: OrbitRadii.mdAll,
                  ),
                  child: QrImageView(
                    data: code.toText(),
                    semanticsLabel: 'Pairing code',
                  ),
                ),
                failure: () => Center(
                  child: Text(
                    'Couldn’t make a code. Close this and try again.',
                    textAlign: TextAlign.center,
                    style: context.text.bodyMedium,
                  ),
                ),
                orElse: () => const Center(child: CircularProgressIndicator()),
              ),
            ),
            const SizedBox(height: OrbitSpacing.md),
            state.maybeWhen(
              ready: (_, expiresAt) => PairingCountdown(
                expiresAt: expiresAt,
                onNewCode: () =>
                    unawaited(context.read<PairingHolderCubit>().open()),
              ),
              orElse: () => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
