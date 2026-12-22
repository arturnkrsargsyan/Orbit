import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/home_shell/widgets/home_tab.dart';
import 'package:orbit/presentation/home_shell/widgets/nav_curve.dart';

/// The phone's tab bar: a slim panel whose top is a shallow arc, with a
/// small planet on it that slides along to the open tab (vault: D054).
/// Icons only; the names are there for screen readers and on a long press.
///
/// It takes up [NavCurve.sideHeight]; the arc's middle rises over the last
/// few pixels of the page, so no empty strip shows beside it.
class CurvedNavBar extends StatelessWidget {
  const CurvedNavBar({required this.open, required this.onOpen, super.key});

  final HomeTab open;
  final ValueChanged<HomeTab> onOpen;

  /// Long enough to follow the planet, short enough not to wait for it.
  static const Duration slide = Duration(milliseconds: 320);

  /// Where [tab]'s middle is across the bar, 0–1.
  static double _middleOf(HomeTab tab) =>
      (tab.index + 0.5) / HomeTab.values.length;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // The gesture area or the three buttons: painted, never used.
    final below = MediaQuery.viewPaddingOf(context).bottom;
    return TweenAnimationBuilder(
      tween: Tween(end: _middleOf(open)),
      duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : slide,
      curve: Curves.easeInOutCubic,
      builder: (context, planetAt, child) => CustomPaint(
        painter: NavCurvePainter(
          panel: colors.surface,
          line: colors.border,
          planet: OrbitPalettes.planetAmber,
          planetAt: planetAt,
        ),
        child: child,
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: below),
        child: SizedBox(
          height: NavCurve.sideHeight,
          child: Row(
            children: [
              for (final tab in HomeTab.values)
                Expanded(
                  child: _NavItem(
                    tab: tab,
                    isOpen: tab == open,
                    // Half of what the arc rises here, so the icon keeps
                    // to the middle of the bar.
                    lift: NavCurve.riseAt(_middleOf(tab)) / 2,
                    onTap: () => onOpen(tab),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.tab,
    required this.isOpen,
    required this.lift,
    required this.onTap,
  });

  /// Smaller than Material's 24: the bar is slim.
  static const double _iconSize = 22;

  /// The tap's glow stays inside the bar.
  static const double _glowRadius = NavCurve.sideHeight / 2;

  final HomeTab tab;
  final bool isOpen;
  final double lift;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Tooltip(
      message: tab.label,
      excludeFromSemantics: true,
      child: Semantics(
        container: true,
        button: true,
        selected: isOpen,
        inMutuallyExclusiveGroup: true,
        label: tab.label,
        child: InkResponse(
          onTap: onTap,
          radius: _glowRadius,
          child: Center(
            child: Transform.translate(
              offset: Offset(0, -lift),
              child: IconTheme.merge(
                data: IconThemeData(
                  size: _iconSize,
                  color: isOpen ? colors.textPrimary : colors.textSecondary,
                ),
                child: HomeTabIcon(tab: tab, isOpen: isOpen),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
