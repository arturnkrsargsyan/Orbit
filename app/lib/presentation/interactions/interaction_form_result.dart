import 'package:orbit_core/orbit_core.dart';

/// What the interaction form closed with, for the screen that opened it.
sealed class InteractionFormResult {
  const InteractionFormResult();
}

final class InteractionSaved extends InteractionFormResult {
  const InteractionSaved(this.interaction);

  final Interaction interaction;
}

final class InteractionDeleted extends InteractionFormResult {
  const InteractionDeleted();
}
