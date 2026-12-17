import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/sync/sync_device.dart';
import 'package:orbit/application/sync/sync_performer/sync_performer_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/sync/widgets/sync_ask_dialog.dart';
import 'package:orbit/presentation/sync/widgets/sync_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// Sync in the background (vault: D041). On a phone: when the app opens or
/// comes back to the front, by itself or after asking, as chosen in
/// Settings (vault: D042). On a PC: listening while a phone is paired,
/// saying when a phone's sync brought something.
///
/// Only news is shown: a sync that found nothing new, or a PC that's off,
/// stays quiet; Settings has the details.
class SyncInBackground extends StatefulWidget {
  const SyncInBackground({required this.child, super.key});

  final Widget child;

  @override
  State<SyncInBackground> createState() => _SyncInBackgroundState();
}

/// Stateful for the lifecycle listener, the subscriptions and when the
/// phone last tried.
class _SyncInBackgroundState extends State<SyncInBackground> {
  /// Switching apps back and forth shouldn't sync each time.
  static const Duration _minGap = Duration(minutes: 1);

  final _isPhone = Locator.syncDevice.role == SyncRole.client;
  SyncPerformerCubit? _performer;
  AppLifecycleListener? _lifecycle;
  StreamSubscription<Object?>? _news;
  DateTime? _lastTry;

  /// While the question is on screen, coming back doesn't ask again.
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    if (_isPhone) {
      final performer = Locator.syncPerformerCubit;
      _performer = performer;
      _news = performer.stream.listen(
        (state) => state.whenOrNull<void>(synced: _showIfNews),
      );
      _lifecycle = AppLifecycleListener(onResume: _sync);
      WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
    } else {
      Locator.syncHostRunner.start();
      _news = Locator.syncHost.events.listen((event) {
        if (event is PhoneSynced) _showIfNews(event.result);
      });
    }
  }

  void _sync() => unawaited(_syncOrAsk());

  Future<void> _syncOrAsk() async {
    final performer = _performer;
    final now = Locator.clock.nowUtc();
    final last = _lastTry;
    if (performer == null ||
        _asking ||
        (last != null && now.difference(last) < _minGap)) {
      return;
    }
    _lastTry = now;
    final pc = (await Locator.syncRepository.watchPaired().first)
        .toNullable()
        ?.firstOrNull;
    // Not paired: nothing to sync with, nothing to ask.
    if (pc == null || !mounted) return;
    final choice = (await Locator.settings.getSyncOnOpen()).getOrElse(
      (_) => SyncOnOpen.ask,
    );
    if (choice == SyncOnOpen.ask) {
      if (!mounted) return;
      _asking = true;
      // Waits its turn: the widget's questions may come up on opening too.
      final answer = await Locator.promptQueue.add(
        () => showSyncAskDialog(context, pcName: pc.name),
      );
      _asking = false;
      switch (answer) {
        case SyncAskAnswer.notNow:
          return;
        case SyncAskAnswer.sync:
          break;
        case SyncAskAnswer.always:
          await Locator.settings.setSyncOnOpen(SyncOnOpen.automatically);
      }
    }
    await performer.syncNow();
  }

  void _showIfNews(SyncResult result) {
    final received = result.received;
    if (!mounted || received.added + received.updated == 0) return;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(SyncLabels.result(result))));
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    unawaited(_news?.cancel());
    unawaited(_performer?.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
