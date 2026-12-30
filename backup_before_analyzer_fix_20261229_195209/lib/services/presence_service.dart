import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

class PresenceService {
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  StreamSubscription<DatabaseEvent>? _connectionSubscription;

  bool _enabled = false;
  int _generation = 0;

  Future<void> start(String uid) async {
    await stop();

    _enabled = true;
    final generation = ++_generation;

    final statusRef = _database.ref('status/$uid');
    final connectedRef = _database.ref('.info/connected');

    _connectionSubscription = connectedRef.onValue.listen((event) async {
      if (!_enabled ||
          generation != _generation ||
          event.snapshot.value != true) {
        return;
      }

      try {
        await statusRef.onDisconnect().set({
          'state': 'offline',
          'last_changed': ServerValue.timestamp,
        });

        if (!_enabled || generation != _generation) return;

        await statusRef.set({
          'state': 'online',
          'last_changed': ServerValue.timestamp,
        });

        debugPrint('Presence: $uid is Online');
      } catch (e) {
        debugPrint('Presence error: $e');
      }
    });
  }

  Future<void> stop() async {
    _enabled = false;
    _generation++;

    await _connectionSubscription?.cancel();
    _connectionSubscription = null;
  }

  Future<void> setOffline(String uid) async {
    _enabled = false;
    _generation++;

    await _connectionSubscription?.cancel();
    _connectionSubscription = null;

    final statusRef = _database.ref('status/$uid');

    try {
      await statusRef.onDisconnect().cancel();

      await statusRef.set({
        'state': 'offline',
        'last_changed': ServerValue.timestamp,
      });

      debugPrint('Presence: $uid is Offline');
    } catch (e) {
      debugPrint('Set Offline error: $e');
      rethrow;
    }
  }
}
