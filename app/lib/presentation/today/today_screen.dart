import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/core/ui/widgets/empty_state.dart';
import 'package:orbit/presentation/core/ui/widgets/orbit_page_header.dart';
import 'package:orbit/presentation/core/utils/date_labels.dart';

@RoutePage()
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final clock = Locator.clock;
    final localNow = clock.nowUtc().add(clock.currentUtcOffset());

    return Scaffold(
      appBar: OrbitPageHeader(
        title: 'Today',
        subtitle: DateLabels.weekdayDayMonth(localNow),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.router.push(const SettingsRoute()),
          ),
        ],
      ),
      body: const EmptyState(
        icon: Icons.wb_sunny_outlined,
        title: 'Your day starts here',
        message:
            'Log how you feel and who you spend time with. '
            'A typical entry takes a few seconds.',
      ),
    );
  }
}
