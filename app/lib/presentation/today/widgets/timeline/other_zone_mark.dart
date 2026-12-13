import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// A small globe after a row's title when it was logged in another time
/// zone, so its time isn't mistaken for local time.
class OtherZoneMark extends StatelessWidget {
  const OtherZoneMark({required this.moment, super.key});

  final LocalMoment moment;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: OrbitSpacing.xs),
      child: Tooltip(
        message: 'Logged at ${DateLabels.utcOffset(moment.offset)}',
        child: Icon(
          Icons.public,
          size: 14,
          color: context.colors.textSecondary,
        ),
      ),
    );
  }
}
