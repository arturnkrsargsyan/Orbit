import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/ui/widgets/empty_state.dart';
import 'package:orbit/presentation/core/ui/widgets/orbit_page_header.dart';

@RoutePage()
class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: OrbitPageHeader(title: 'Map'),
      body: EmptyState(
        icon: Icons.bubble_chart_outlined,
        title: 'Your orbit is empty',
        message:
            'Add people and how they know each other to see the map of '
            'everyone around you.',
      ),
    );
  }
}
