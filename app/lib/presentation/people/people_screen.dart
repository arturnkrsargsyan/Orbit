import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/ui/widgets/empty_state.dart';
import 'package:orbit/presentation/core/ui/widgets/orbit_page_header.dart';

@RoutePage()
class PeopleScreen extends StatelessWidget {
  const PeopleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: OrbitPageHeader(title: 'People'),
      body: EmptyState(
        icon: Icons.people_outline,
        title: 'No one here yet',
        message:
            'Add the people who matter to you: their character, your '
            'history together, and how often you’d like to talk.',
      ),
    );
  }
}
