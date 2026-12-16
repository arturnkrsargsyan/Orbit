import 'package:material_ui/material_ui.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/sync/widgets/sync_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// A paired phone on the PC: name, last sync, and Forget.
class PairedDeviceTile extends StatelessWidget {
  const PairedDeviceTile({
    required this.device,
    required this.onForget,
    super.key,
  });

  final PairedDevice device;
  final VoidCallback onForget;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.smartphone_outlined),
      title: Text(device.name),
      subtitle: Text(
        SyncLabels.lastSynced(device.lastSyncAt, Locator.clock.nowUtc()),
      ),
      trailing: IconButton(
        tooltip: 'Forget',
        icon: const Icon(Icons.link_off),
        onPressed: onForget,
      ),
    );
  }
}
