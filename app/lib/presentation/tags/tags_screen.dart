import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/tags/tags_watcher/tags_watcher_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/layout/readable_width.dart';
import 'package:orbit/presentation/core/ui/widgets/section_label.dart';
import 'package:orbit/presentation/tags/utils/tag_kind_labels.dart';
import 'package:orbit/presentation/tags/widgets/tag_kind_tile.dart';
import 'package:orbit_core/orbit_core.dart';

/// Settings → Tags (vault: D049): every kind of tag, by where it's used,
/// with how many you have. Each opens its list to order and edit.
@RoutePage()
class TagsScreen extends StatelessWidget implements AutoRouteWrapper {
  const TagsScreen({super.key});

  @override
  Widget wrappedRoute(BuildContext context) => BlocProvider(
    create: (_) => Locator.tagsWatcherCubit..start(TagKind.values.toSet()),
    child: this,
  );

  @override
  Widget build(BuildContext context) {
    final tags = context.select(
      (TagsWatcherCubit cubit) =>
          cubit.state.whenOrNull(success: (tags) => tags) ?? const {},
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Tags')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: OrbitSpacing.xl)
            .readable(context),
        children: [
          for (final (section, kinds) in TagKindLabels.sections) ...[
            SectionLabel(section),
            for (final kind in kinds)
              TagKindTile(kind: kind, count: tags[kind]?.length),
          ],
        ],
      ),
    );
  }
}
