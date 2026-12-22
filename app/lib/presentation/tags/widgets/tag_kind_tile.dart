import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/tags/utils/tag_kind_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// One kind on Settings → Tags, opening its list.
class TagKindTile extends StatelessWidget {
  const TagKindTile({required this.kind, required this.count, super.key});

  final TagKind kind;

  /// How many tags of [kind]; null while loading.
  final int? count;

  @override
  Widget build(BuildContext context) {
    final count = this.count;
    return ListTile(
      title: Text(TagKindLabels.title(kind)),
      subtitle: count == null ? null : Text(TagKindLabels.count(count)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.router.push(TagKindRoute(kind: kind)),
    );
  }
}
