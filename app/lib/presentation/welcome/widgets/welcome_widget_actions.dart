import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/welcome/welcome_setup_holder/welcome_setup_holder_cubit.dart';
import 'package:orbit/presentation/welcome/widgets/welcome_next_button.dart';
import 'package:orbit/presentation/welcome/widgets/welcome_offer_buttons.dart';

/// "Add widget" or "Not now"; only Next where it's added by hand.
class WelcomeWidgetActions extends StatelessWidget {
  const WelcomeWidgetActions({required this.onDone, super.key});

  /// On to the next page.
  final VoidCallback onDone;

  Future<void> _add(BuildContext context) async {
    await context.read<WelcomeSetupHolderCubit>().addWidget();
    onDone();
  }

  @override
  Widget build(BuildContext context) {
    final canPin = context.select(
      (WelcomeSetupHolderCubit c) => c.state.canPin,
    );
    if (!canPin) return WelcomeNextButton(onPressed: onDone);
    return WelcomeOfferButtons(
      label: 'Add widget',
      onYes: () => unawaited(_add(context)),
      onNotNow: onDone,
    );
  }
}
