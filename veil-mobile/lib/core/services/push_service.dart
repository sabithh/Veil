import 'dart:developer' as developer;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
import 'package:supabase_flutter/supabase_flutter.dart';

class PushService {
  final SupabaseClient _supabase;
  final String _myUserId;

  PushService({required SupabaseClient supabase, required String myUserId})
      : _supabase = supabase,
        _myUserId = myUserId;

  Future<void> initialize() async {
    final messaging = FirebaseMessaging.instance;

    // Request permission (Android 13+ needs this; silently granted on older).
    await messaging.requestPermission(alert: true, badge: false, sound: true);

    // Register the current token and re-register on refresh.
    final token = await messaging.getToken();
    if (token != null) await _upsertToken(token);
    messaging.onTokenRefresh.listen(_upsertToken);
  }

  Future<void> _upsertToken(String token) async {
    try {
      await _supabase.from('fcm_tokens').upsert({
        'user_id':    _myUserId,
        'token':      token,
        'platform':   defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (e) {
      developer.log('FCM token upsert failed', name: 'PushService', error: e);
    }
  }

  /// Ask the server to push a notification to [toUserId]'s device.
  /// Called by the sender — fires-and-forgets so it never blocks the UI.
  Future<void> notifyUser({
    required String toUserId,
    required String title,
    required String body,
    String? friendId,
  }) async {
    try {
      await _supabase.functions.invoke(
        'send-push',
        body: {
          'to_user_id': toUserId,
          'title': title,
          'body': body,
          if (friendId != null) 'friend_id': friendId,
        },
      );
    } catch (e) {
      developer.log('Push notify failed', name: 'PushService', error: e);
    }
  }
}
