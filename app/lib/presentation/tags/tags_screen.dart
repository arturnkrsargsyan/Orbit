import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/tags/tags_watcher/tags_watcher_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/settings/widgets/settings_card.dart';
import 'package:orbit/presentation/settings/widgets/settings_page.dart';
import 'package:orbit/presentation/settings/widgets/settings_row.dart';
import 'package:orbit/presentation/tags/utils/tag_kind_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// Settings → Tags (vault: D049, D056): every kind of tag, by where it's
/// used, with how many you have. Each opens its list to order and edit.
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
    return SettingsPage(
      title: 'Tags',
      children: [
        for (final (section, kinds) in TagKindLabels.sections)
          SettingsCard(
            title: section,
            children: [
              for (final kind in kinds)
                SettingsRow(
                  title: TagKindLabels.title(kind),
                  value: switch (tags[kind]) {
                    null => null,
                    final tags => TagKindLabels.count(tags.length),
                  },
                  onTap: () => context.router.push(TagKindRoute(kind: kind)),
                ),
            ],
          ),
      ],
    );
  }
}
