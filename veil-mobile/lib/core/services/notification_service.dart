import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'package:cryptography/cryptography.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../features/radio/services/radio_manager.dart';
import '../../features/radio/protocol/packet.dart';
import '../crypto/encryptor.dart';

class NotificationService {
  final SupabaseClient _supabase;
  final VeilRadioInterface _radio;
  final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey;
  final String _myUserId;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  StreamSubscription<RadioPacket>? _radioSub;
  RealtimeChannel? _friendRequestChannel;

  // One Supabase Realtime channel per paired friend for online-mode messages.
  final List<RealtimeChannel> _dmChannels = [];

  // friendId → username cache (pre-populated at init, invalidated on changes).
  final Map<String, String> _friendNameCache = {};

  /// Set by the chat screen so we skip notifications for the open conversation.
  static String? currentlyViewingFriendId;

  NotificationService({
    required SupabaseClient supabase,
    required VeilRadioInterface radio,
    required this.scaffoldMessengerKey,
    required String myUserId,
  })  : _supabase = supabase,
        _radio = radio,
        _myUserId = myUserId;

  Future<void> initialize() async {
    await Permission.notification.request();

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    await _plugin.initialize(
      settings: const InitializationSettings(android: androidSettings),
      onDidReceiveNotificationResponse: (_) {},
    );

    // Android 8+ (API 26+) requires the channel to exist before any
    // notification is shown on it. Creating it here is idempotent — Android
    // ignores duplicate creates with the same ID.
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(const AndroidNotificationChannel(
          'veil_main_channel',
          'Veil Messages',
          description: 'Encrypted message and friend request notifications',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
        ));

    // Pre-warm the friend cache so offline radio notifications work immediately
    // without waiting for the first incoming packet to trigger a network call.
    await _refreshFriendCache();

    _listenForRadioMessages();
    _subscribeToDmChannels();
    _listenForFriendRequests();
  }

  // ─── Radio (offline) message notifications ──────────────────────────────────

  void _listenForRadioMessages() {
    _radioSub = _radio.receivedPackets.listen((packet) async {
      if (packet.type != PacketType.message) return;
      if (packet.fromId == _myUserId) return;
      if (packet.isExpired) return;
      if (packet.fromId == currentlyViewingFriendId) return;

      final friendName = _friendNameCache[packet.fromId];
      if (friendName == null) return; // not a known friend

      final preview = await _tryDecryptRadio(packet);
      _showNotification(friendName, preview);
    });
  }

  // ─── Online (internet) message notifications ────────────────────────────────

  /// Subscribe to each paired friend's DM broadcast channel.
  /// When a 'msg' event arrives we decrypt and show a local notification.
  /// This fires even when the chat screen is not open (app in background).
  void _subscribeToDmChannels() {
    for (final entry in _friendNameCache.entries) {
      _bindDmChannel(friendId: entry.key, friendName: entry.value);
    }
  }

  void _bindDmChannel({required String friendId, required String friendName}) {
    final sorted = [_myUserId, friendId]..sort();
    final topic  = 'veil:dm:${sorted[0]}:${sorted[1]}';

    final ch = _supabase.channel(topic);
    ch.onBroadcast(
      event: 'msg',
      callback: (payload) async {
        if (friendId == currentlyViewingFriendId) return;
        try {
          final inner = payload['payload'] is Map<String, dynamic>
              ? payload['payload'] as Map<String, dynamic>
              : payload;
          final fromId = inner['fr'] as String?;
          if (fromId == null || fromId == _myUserId) return;

          final ct      = inner['ct'] as String? ?? '';
          final preview = await _tryDecryptOnline(ct, friendId);
          _showNotification(friendName, preview);
        } catch (_) {}
      },
    ).subscribe();
    _dmChannels.add(ch);
  }

  Future<String> _tryDecryptOnline(String ct, String friendId) async {
    try {
      final key     = await _deriveSharedKey(_myUserId, friendId);
      final plain   = await VeilEncryptor.decrypt(ct, VeilEncryptor.keyFromBase64(key));
      final json    = jsonDecode(plain) as Map<String, dynamic>;
      final text    = (json['text'] as String?)?.trim() ?? '';
      if (text.isEmpty) return 'New encrypted message';
      return text.length > 120 ? '${text.substring(0, 120)}...' : text;
    } catch (_) {
      return 'New encrypted message';
    }
  }

  // ─── Friend cache ───────────────────────────────────────────────────────────

  Future<void> _refreshFriendCache() async {
    try {
      final rows = await _supabase
          .from('friend_requests')
          .select(
            'from_user_id, to_user_id, '
            'from_profile:profiles!from_user_id(username), '
            'to_profile:profiles!to_user_id(username)',
          )
          .eq('status', 'accepted')
          .or('from_user_id.eq.$_myUserId,to_user_id.eq.$_myUserId');

      _friendNameCache.clear();
      for (final row in (rows as List)) {
        final fromId       = row['from_user_id'] as String;
        final toId         = row['to_user_id']   as String;
        final otherId      = fromId == _myUserId ? toId : fromId;
        final otherProfile = (fromId == _myUserId
            ? row['to_profile']
            : row['from_profile']) as Map<String, dynamic>?;
        final username = otherProfile?['username'] as String?;
        if (username != null) _friendNameCache[otherId] = username;
      }
    } catch (e, st) {
      developer.log('Friend cache refresh failed',
          name: 'NotificationService', error: e, stackTrace: st);
    }
  }

  // ─── Friend requests ────────────────────────────────────────────────────────

  void _listenForFriendRequests() {
    _friendRequestChannel = _supabase
        .channel('public:friend_requests')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'friend_requests',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'to_user_id',
            value: _myUserId,
          ),
          callback: (_) {
            _invalidateFriendCache();
            _showNotification('Friend Request', 'New friend request received!');
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'friend_requests',
          callback: (payload) {
            final row    = payload.newRecord;
            final fromId = row['from_user_id'] as String?;
            final toId   = row['to_user_id']   as String?;
            if (fromId == _myUserId || toId == _myUserId) {
              _invalidateFriendCache();
            }
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.delete,
          schema: 'public',
          table: 'friend_requests',
          callback: (_) => _invalidateFriendCache(),
        )
        .subscribe();
  }

  void _invalidateFriendCache() {
    // Tear down existing DM channels before rebuilding so we don't leak
    // subscriptions or miss newly-added friends.
    for (final ch in _dmChannels) {
      try { _supabase.removeChannel(ch); } catch (_) {}
    }
    _dmChannels.clear();
    _friendNameCache.clear();

    _refreshFriendCache().then((_) => _subscribeToDmChannels());
  }

  // ─── Decrypt helpers ────────────────────────────────────────────────────────

  Future<String> _tryDecryptRadio(RadioPacket packet) async {
    try {
      final key       = await _deriveSharedKey(_myUserId, packet.fromId);
      final plain     = await VeilEncryptor.decrypt(
          packet.encryptedPayload, VeilEncryptor.keyFromBase64(key));
      final json      = jsonDecode(plain) as Map<String, dynamic>;
      final text      = (json['text'] as String?)?.trim() ?? '';
      if (text.isEmpty) return 'New encrypted message';
      return text.length > 120 ? '${text.substring(0, 120)}...' : text;
    } catch (_) {
      return 'New encrypted message';
    }
  }

  Future<String> _deriveSharedKey(String userA, String userB) async {
    final pair   = [userA, userB]..sort();
    final digest = await Sha256().hash(utf8.encode('${pair[0]}:${pair[1]}'));
    return base64Encode(digest.bytes);
  }

  // ─── Show notification ──────────────────────────────────────────────────────

  Future<void> _showNotification(String title, String body) async {
    try {
      const AndroidNotificationDetails androidDetails =
          AndroidNotificationDetails(
        'veil_main_channel',
        'Veil Messages',
        channelDescription: 'Encrypted message and friend request notifications',
        importance:   Importance.max,
        priority:     Priority.high,
        ticker:       'New Veil message',
        // Do NOT set icon here — it falls back to the one in
        // AndroidInitializationSettings which is correctly resolved by the plugin.
        visibility:       NotificationVisibility.private,
        playSound:        true,
        enableVibration:  true,
        enableLights:     true,
        ledColor:         Color(0xFF7C3AED),
        ledOnMs:          500,
        ledOffMs:         1000,
      );
      await _plugin.show(
        id:                  DateTime.now().millisecondsSinceEpoch % 100000,
        title:               title,
        body:                body,
        notificationDetails: const NotificationDetails(android: androidDetails),
      );
    } catch (e, st) {
      developer.log('Failed to show notification',
          name: 'NotificationService', error: e, stackTrace: st);
    }
  }

  // ─── Dispose ────────────────────────────────────────────────────────────────

  void dispose() {
    _radioSub?.cancel();
    if (_friendRequestChannel != null) {
      _supabase.removeChannel(_friendRequestChannel!);
    }
    for (final ch in _dmChannels) {
      try { _supabase.removeChannel(ch); } catch (_) {}
    }
    _dmChannels.clear();
  }
}
