// Veil Friends Repository

import 'dart:convert';
import 'dart:developer' as developer;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FriendsRepository {
  final SupabaseClient _supabase;

  static const _cacheKeyFriends = 'veil.friends.cache.v1';
  static const _cacheKeyPending = 'veil.pending_requests.cache.v1';

  FriendsRepository({required SupabaseClient supabase}) : _supabase = supabase;

  Future<List<FriendSearchResult>> searchUsers(String query) async {
    final currentUserId = _supabase.auth.currentUser?.id;
    if (currentUserId == null) throw Exception('Not authenticated');

    final response = await _supabase
        .from('profiles')
        // Select only the fields used by FriendSearchResult — avoids transferring
        // x25519_public_key and other large fields unnecessarily.
        .select('id, username, public_key, avatar_url')
      .neq('id', currentUserId)
        .ilike('username', '%$query%')
        .limit(10);
        
    return (response as List)
        .map((e) => FriendSearchResult.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<String> sendFriendRequest(String targetUsername) async {
    // 1. Get target user ID
    final profile = await _supabase
        .from('profiles')
        .select('id')
        .eq('username', targetUsername)
        .single();
        
    final targetId = profile['id'] as String;
    final currentUserId = _supabase.auth.currentUser?.id;
    if (currentUserId == null) throw Exception('Not authenticated');

    if (targetId == currentUserId) {
      throw Exception('You cannot send a request to yourself.');
    }

    final existing = await _supabase
        .from('friend_requests')
        .select('id, status, from_user_id, to_user_id')
        .or(
          'and(from_user_id.eq.$currentUserId,to_user_id.eq.$targetId),'
          'and(from_user_id.eq.$targetId,to_user_id.eq.$currentUserId)',
        )
        .limit(1);

    if (existing.isNotEmpty) {
      final row = existing.first;
      final status = row['status'] as String? ?? 'pending';
      final fromId = row['from_user_id'] as String?;

      if (status == 'accepted') {
        throw Exception('You are already connected to this user.');
      }

      if (fromId == currentUserId) {
        throw Exception('Friend request already sent.');
      }

      throw Exception('This user already sent you a request. Accept it in pending requests.');
    }

    // 2. Insert request
    final insertResponse = await _supabase.from('friend_requests').insert({
      'from_user_id': currentUserId,
      'to_user_id': targetId,
      'status': 'pending',
    }).select().single();
    
    return insertResponse['id'] as String;
  }

  Future<void> acceptFriendRequest(String requestId) async {
    await _supabase
        .from('friend_requests')
        .update({'status': 'accepted'})
        .eq('id', requestId);
  }

  /// Permanently remove a friendship.
  /// Deletes the `friend_requests` row that established the pair (regardless
  /// of which side accepted) and clears the local cache so the UI updates
  /// immediately. Caller is responsible for clearing any FriendConfig in the
  /// local DB.
  Future<void> deleteFriend(String pairId) async {
    await _supabase
        .from('friend_requests')
        .delete()
        .eq('id', pairId);
    // Invalidate cache so next listFriends() refetches fresh.
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_cacheKeyFriends);
    } catch (e, st) {
      developer.log('Failed to invalidate cache after deleteFriend', name: 'FriendsRepository', error: e, stackTrace: st);
    }
  }

  Future<List<FriendListItem>> listFriends() async {
    // Offline-first: try the network, but fall back to the last-known cache if
    // the call fails. The app's core messaging value works without internet, so
    // surfacing a hard error here would block the user for no reason.
    final currentUserId = _supabase.auth.currentUser?.id;
    if (currentUserId == null) throw Exception('Not authenticated');
    try {
      final requests = await _supabase
          .from('friend_requests')
          .select(
            'id, from_user_id, to_user_id, created_at, '
            'from_profile:profiles!from_user_id(username, public_key, x25519_public_key), '
            'to_profile:profiles!to_user_id(username, public_key, x25519_public_key)',
          )
          .eq('status', 'accepted')
          .or('from_user_id.eq.$currentUserId,to_user_id.eq.$currentUserId');

      final friends = <FriendListItem>[];
      for (final req in requests) {
        final isSender = req['from_user_id'] == currentUserId;
        final friendProfile = (isSender ? req['to_profile'] : req['from_profile'])
            as Map<String, dynamic>?;
        final friendId = isSender
            ? req['to_user_id'] as String
            : req['from_user_id'] as String;

        friends.add(FriendListItem(
          pairId: req['id'] as String,
          friendId: friendId,
          friendUsername: friendProfile?['username'] as String? ?? friendId,
          friendPublicKey: friendProfile?['public_key'] as String? ?? '',
          friendX25519PublicKey:
              friendProfile?['x25519_public_key'] as String?,
          pairedAt: DateTime.parse(req['created_at'] as String),
        ));
      }

      await _writeCache(_cacheKeyFriends, friends.map((f) => f.toJson()).toList());
      return friends;
    } catch (e, st) {
      developer.log(
        'listFriends network call failed, falling back to cached friend list (data may be stale)',
        name: 'FriendsRepository',
        error: e,
        stackTrace: st,
      );
      return await _readCache(
        _cacheKeyFriends,
        (json) => FriendListItem.fromJson(json),
      );
    }
  }

  Future<List<PendingRequest>> listPendingRequests() async {
    final currentUserId = _supabase.auth.currentUser?.id;
    if (currentUserId == null) throw Exception('Not authenticated');
    try {
      final response = await _supabase
          .from('friend_requests')
        .select('id, from_user_id, created_at, sender_profile:profiles!from_user_id(username)')
          .eq('to_user_id', currentUserId)
          .eq('status', 'pending');

      final pending = response
          .map((req) => PendingRequest(
                requestId: req['id'] as String,
                senderId: req['from_user_id'] as String,
                senderUsername: (req['sender_profile'] as Map<String, dynamic>?)?['username'] as String?
                    ?? req['from_user_id'] as String,
                createdAt: DateTime.parse(req['created_at'] as String),
              ))
          .toList();

      await _writeCache(_cacheKeyPending, pending.map((p) => p.toJson()).toList());
      return pending;
    } catch (e, st) {
      developer.log('listPendingRequests network call failed, falling back to cache', name: 'FriendsRepository', error: e, stackTrace: st);
      return await _readCache(
        _cacheKeyPending,
        (json) => PendingRequest.fromJson(json),
      );
    }
  }

  Future<void> _writeCache(String key, List<Map<String, dynamic>> rows) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, jsonEncode(rows));
    } catch (e, st) {
      developer.log('Failed to write cache for $key', name: 'FriendsRepository', error: e, stackTrace: st);
    }
  }

  Future<List<T>> _readCache<T>(
    String key,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) return <T>[];
      final decoded = jsonDecode(raw) as List;
      return decoded
          .map((e) => fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e, st) {
      developer.log('Failed to read cache for $key', name: 'FriendsRepository', error: e, stackTrace: st);
      return <T>[];
    }
  }
}

class FriendSearchResult {
  final String id;
  final String username;
  final String publicKey;
  const FriendSearchResult({required this.id, required this.username, required this.publicKey});
  factory FriendSearchResult.fromJson(Map<String, dynamic> j) => FriendSearchResult(
    id: j['id'] as String, username: j['username'] as String, publicKey: j['public_key'] as String,
  );
}

class FriendListItem {
  final String pairId;
  final String friendId;
  final String friendUsername;
  final String friendPublicKey;
  final String? friendX25519PublicKey;
  final DateTime pairedAt;
  const FriendListItem({
    required this.pairId,
    required this.friendId,
    required this.friendUsername,
    required this.friendPublicKey,
    this.friendX25519PublicKey,
    required this.pairedAt,
  });
  factory FriendListItem.fromJson(Map<String, dynamic> j) => FriendListItem(
    pairId: j['pair_id'] as String,
    friendId: j['friend_id'] as String,
    friendUsername: j['friend_username'] as String,
    friendPublicKey: j['friend_public_key'] as String,
    friendX25519PublicKey: j['friend_x25519_public_key'] as String?,
    pairedAt: DateTime.parse(j['paired_at'] as String),
  );
  Map<String, dynamic> toJson() => {
    'pair_id': pairId,
    'friend_id': friendId,
    'friend_username': friendUsername,
    'friend_public_key': friendPublicKey,
    if (friendX25519PublicKey != null)
      'friend_x25519_public_key': friendX25519PublicKey,
    'paired_at': pairedAt.toIso8601String(),
  };
}

class PendingRequest {
  final String requestId;
  final String senderId;
  final String senderUsername;
  final DateTime createdAt;
  const PendingRequest({
    required this.requestId, required this.senderId,
    required this.senderUsername, required this.createdAt,
  });
  factory PendingRequest.fromJson(Map<String, dynamic> j) => PendingRequest(
    requestId: j['request_id'] as String,
    senderId: j['sender_id'] as String,
    senderUsername: j['sender_username'] as String,
    createdAt: DateTime.parse(j['created_at'] as String),
  );
  Map<String, dynamic> toJson() => {
    'request_id': requestId,
    'sender_id': senderId,
    'sender_username': senderUsername,
    'created_at': createdAt.toIso8601String(),
  };
}
