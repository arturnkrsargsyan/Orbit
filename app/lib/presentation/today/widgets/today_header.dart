import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/core/ui/layout/breakpoints.dart';
import 'package:orbit/presentation/core/ui/widgets/orbit_page_header.dart';
import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// Today's top bar: the shown day as the title ("Today", "Yesterday", …)
/// with its date above it, arrows to step a day, and Settings.
///
/// Tapping the title opens a date picker through [onPickDay].
class TodayHeader extends StatelessWidget implements PreferredSizeWidget {
  const TodayHeader({
    required this.day,
    required this.today,
    required this.onPickDay,
    required this.onPreviousDay,
    required this.onNextDay,
    super.key,
  });

  /// The day on screen.
  final LocalDate day;
  final LocalDate today;
  final VoidCallback onPickDay;
  final VoidCallback onPreviousDay;

  /// Disabled while today is shown: future days can't be opened.
  final VoidCallback onNextDay;

  /// Below this screen width the date above the title is abbreviated
  /// ("Sat, 12 Dec"), so it isn't cut off on small phones.
  static const double _compactWidth = 360;

  @override
  Size get preferredSize => const Size.fromHeight(OrbitPageHeader.height);

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < _compactWidth;
    return OrbitPageHeader(
      title: DateLabels.dayTitle(day, today),
      subtitle: isCompact
          ? DateLabels.compactDate(day, today)
          : DateLabels.fullDate(day, today),
      onTitleTap: onPickDay,
      titleTapHint: 'Choose a day',
      actions: [
        IconButton(
          tooltip: 'Previous day',
          icon: const Icon(Icons.chevron_left),
          onPressed: onPreviousDay,
        ),
        IconButton(
          tooltip: 'Next day',
          icon: const Icon(Icons.chevron_right),
          onPressed: day == today ? null : onNextDay,
        ),
        // On wide screens Settings sits at the bottom of the rail (D039).
        if (MediaQuery.sizeOf(context).width < OrbitBreakpoints.navigationRail)
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.router.push(const SettingsRoute()),
          ),
      ],
    );
  }
}
