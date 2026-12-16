import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:async/async.dart';
import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/domain/sync/sync_message.dart';
import 'package:orbit_core/src/infrastructure/core/guard.dart';

/// One WebSocket, as JSON objects in and out (vault: D041).
class SyncWire {
  SyncWire(this._socket, {this.peerName}) : _incoming = StreamQueue(_socket);

  final WebSocket _socket;
  final StreamQueue<Object?> _incoming;

  /// Named in failures once known.
  String? peerName;

  /// Long enough for a big batch over slow Wi-Fi, short enough that a PC
  /// that went to sleep doesn't leave the phone waiting.
  static const Duration replyTimeout = Duration(seconds: 30);

  void send(Map<String, Object?> json) => _socket.add(jsonEncode(json));

  void sendMessage(SyncMessage message) => send(message.toJson());

  /// The next object; fails as lost when the other side closed, went
  /// quiet, or sent something that isn't JSON.
  Future<Map<String, Object?>> next() async {
    try {
      if (!await _incoming.hasNext.timeout(replyTimeout)) throw _lost();
      return switch (jsonDecode(await _incoming.next as String)) {
        final Map<String, Object?> json => json,
        _ => throw _lost(),
      };
    } on FailureException {
      rethrow;
    } on Object {
      throw _lost();
    }
  }

  /// The next [SyncMessage]; anything else counts as lost.
  Future<SyncMessage> nextMessage() async {
    try {
      return SyncMessage.fromJson(await next());
    } on FormatException {
      throw _lost();
    }
  }

  Future<void> close() async {
    await _socket.close();
    await _incoming.cancel();
  }

  FailureException _lost() => FailureException(
    SyncConnectionFailure(SyncConnectionProblem.lost, peerName: peerName),
  );
}
