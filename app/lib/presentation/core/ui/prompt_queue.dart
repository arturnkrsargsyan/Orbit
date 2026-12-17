import 'package:injectable/injectable.dart';

/// One question on screen at a time. On opening, Orbit may want to ask
/// about syncing and about the widget; they take turns instead of stacking.
@lazySingleton
class PromptQueue {
  Future<void> _last = Future.value();

  /// Runs [ask] once every earlier question has been answered.
  Future<T> add<T>(Future<T> Function() ask) {
    final result = _last.then((_) => ask());
    _last = result.then<void>((_) {}, onError: (_) {});
    return result;
  }
}
