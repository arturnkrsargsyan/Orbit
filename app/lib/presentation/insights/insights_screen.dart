import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/ui/widgets/empty_state.dart';
import 'package:orbit/presentation/core/ui/widgets/orbit_page_header.dart';

@RoutePage()
class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: OrbitPageHeader(title: 'Insights'),
      body: EmptyState(
        icon: Icons.insights_outlined,
        title: 'Patterns take a little time',
        message:
            'As you log, Orbit shows what tends to lift you and what drains '
            'you. An insight only appears once there’s enough behind it.',
      ),
    );
  }
}
