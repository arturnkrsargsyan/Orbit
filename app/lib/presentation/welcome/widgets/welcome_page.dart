import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/welcome/widgets/welcome_art.dart';

/// One page of the welcome: art, a title and a few words. Scrolls when a
/// small screen or large text needs it.
class WelcomePage extends StatelessWidget {
  const WelcomePage({
    required this.icon,
    required this.turn,
    required this.title,
    required this.body,
    this.child,
    super.key,
  });

  final IconData icon;
  final double turn;
  final String title;
  final String body;

  /// Something to choose below the words, such as the reminder kinds.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.xl),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              WelcomeArt(icon: icon, turn: turn),
              const SizedBox(height: OrbitSpacing.xxl),
              Text(
                title,
                textAlign: TextAlign.center,
                style: context.text.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: OrbitSpacing.md),
              Text(
                body,
                textAlign: TextAlign.center,
                style: context.text.bodyLarge?.copyWith(
                  color: context.colors.textSecondary,
                ),
              ),
              if (child case final child?) ...[
                const SizedBox(height: OrbitSpacing.lg),
                child,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
