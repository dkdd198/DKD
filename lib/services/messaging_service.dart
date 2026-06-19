import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../core/util/global_keys.dart';

/// FCM wiring: notification permission, registering this device's token to the
/// signed-in user's Firestore doc, and surfacing foreground pushes in-app.
///
/// Background/terminated notifications are shown by the OS automatically (the
/// backend sends a `notification` payload); this service handles the
/// foreground case, where the OS stays silent and the app must react itself.
class MessagingService {
  MessagingService._();
  static final MessagingService instance = MessagingService._();

  final FirebaseMessaging _fm = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String? _registeredUid;
  bool _listenersAttached = false;

  /// Call once the user is signed in. Idempotent per uid.
  Future<void> registerForUser(String uid) async {
    if (_registeredUid == uid) return;
    _registeredUid = uid;

    await _fm.requestPermission(alert: true, badge: true, sound: true);

    // Foreground + tap listeners are global; attach them only once.
    if (!_listenersAttached) {
      _listenersAttached = true;
      FirebaseMessaging.onMessage.listen(_showForeground);
    }

    try {
      final token = await _fm.getToken();
      if (token != null) await _saveToken(uid, token);
    } catch (_) {
      // getToken can fail on emulators / missing Play Services — non-fatal.
    }
    _fm.onTokenRefresh.listen((t) => _saveToken(uid, t));
  }

  Future<void> _saveToken(String uid, String token) async {
    await _firestore.collection(AppConstants.usersCollection).doc(uid).set(
      {'fcmTokens': FieldValue.arrayUnion([token])},
      SetOptions(merge: true),
    );
  }

  /// Stop this device receiving the user's notifications (call on sign-out).
  Future<void> unregister() async {
    final uid = _registeredUid;
    _registeredUid = null;
    if (uid == null) return;
    try {
      final token = await _fm.getToken();
      if (token != null) {
        await _firestore.collection(AppConstants.usersCollection).doc(uid).set(
          {'fcmTokens': FieldValue.arrayRemove([token])},
          SetOptions(merge: true),
        );
      }
    } catch (_) {/* best effort */}
  }

  void _showForeground(RemoteMessage message) {
    final n = message.notification;
    if (n == null) return;
    final text = n.title != null ? '${n.title} — ${n.body ?? ''}' : (n.body ?? '');
    scaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(content: Text(text), duration: const Duration(seconds: 4)),
    );
  }
}
