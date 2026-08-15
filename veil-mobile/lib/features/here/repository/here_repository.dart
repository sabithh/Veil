// HERE Repository — Supabase interactions for the HERE photo feature

import 'dart:async';
import 'dart:developer' as developer;
import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/here_post.dart';

class HereRepository {
  final SupabaseClient _supabase;
  static const _bucket = 'here-photos';
  static const _maxDailyPosts = 5;

  HereRepository({required SupabaseClient supabase}) : _supabase = supabase;

  String? get _currentUserId => _supabase.auth.currentUser?.id;
  String? get currentUserId => _currentUserId;
  String? get currentUsername =>
      _supabase.auth.currentUser?.userMetadata?['username'] as String? ??
      _supabase.auth.currentUser?.email?.split('@').first;


  // ─── Create Post ──────────────────────────────────────────────────────────

  /// Uploads [photoBytes] to Supabase Storage, inserts a `here_posts` row,
  /// and optionally inserts visibility list entries.
  /// Returns the created [HerePost].
  Future<HerePost> createPost({
    required Uint8List photoBytes,
    required String caption,
    required String visibility,
    List<String> visibilityList = const [],
  }) async {
    final userId = _currentUserId;
    if (userId == null) throw Exception('Not authenticated');

    // Check daily limit client-side first (DB trigger is the real guard)
    final todayCount = await getTodayPostCount();
    if (todayCount >= _maxDailyPosts) {
      throw Exception('Daily post limit reached. You can only post $_maxDailyPosts photos per day.');
    }

    // Upload photo to storage
    final photoId = const Uuid().v4();
    final storagePath = '$userId/$photoId.jpg';

    await _supabase.storage.from(_bucket).uploadBinary(
      storagePath,
      photoBytes,
      fileOptions: const FileOptions(contentType: 'image/jpeg'),
    );

    // Generate a 10-year signed URL (RLS already enforces friend access —
    // this ensures only authenticated callers with a valid token can view it).
    final signedResult = await _supabase.storage
        .from(_bucket)
        .createSignedUrl(storagePath, 60 * 60 * 24 * 365 * 10); // 10 years
    final photoUrl = signedResult;

    // Insert post row
    final response = await _supabase
        .from('here_posts')
        .insert({
          'user_id': userId,
          'photo_url': photoUrl,
          'caption': caption,
          'visibility': visibility,
        })
        .select('*, profile:profiles!user_id(username, avatar_url), here_pulses(user_id)')
        .single();

    response['current_user_id_context'] = userId;
    final post = HerePost.fromJson(response);

    // Insert visibility list entries if using custom list
    if (visibility == 'list' && visibilityList.isNotEmpty) {
      final entries = visibilityList
          .map((uid) => {
                'post_id': post.id,
                'allowed_user_id': uid,
              })
          .toList();
      await _supabase.from('here_visibility_lists').insert(entries);
    }

    return post.copyWith(visibilityList: visibilityList);
  }

  // ─── Feed ─────────────────────────────────────────────────────────────────

  /// Fetches posts visible to the current user (from friends), newest first.
  /// RLS handles visibility filtering on the server side.
  Future<List<HerePost>> getFeed({int limit = 50, int offset = 0}) async {
    final userId = _currentUserId;
    if (userId == null) throw Exception('Not authenticated');

    try {
      final response = await _supabase
          .from('here_posts')
          .select('*, profile:profiles!user_id(username, avatar_url), here_pulses(user_id)')
          .neq('user_id', userId) // Exclude own posts from feed
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      final healedResponse = await _healExpiredUrls(response as List);

      return healedResponse.map((e) {
        final map = e as Map<String, dynamic>;
        map['current_user_id_context'] = userId;
        return HerePost.fromJson(map);
      }).toList();
    } catch (e, st) {
      developer.log('Failed to fetch HERE feed', name: 'HereRepository', error: e, stackTrace: st);
      return [];
    }
  }

  // ─── My Posts (Profile Grid) ──────────────────────────────────────────────

  /// Fetches the current user's posts for their profile grid.
  Future<List<HerePost>> getMyPosts() async {
    final userId = _currentUserId;
    if (userId == null) throw Exception('Not authenticated');

    try {
      final response = await _supabase
          .from('here_posts')
          .select('*, profile:profiles!user_id(username, avatar_url), here_visibility_lists(allowed_user_id), here_pulses(user_id)')
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      final healedResponse = await _healExpiredUrls(response as List);

      return healedResponse.map((e) {
        final map = e as Map<String, dynamic>;
        map['current_user_id_context'] = userId;
        return HerePost.fromJson(map);
      }).toList();
    } catch (e, st) {
      developer.log('Failed to fetch my HERE posts', name: 'HereRepository', error: e, stackTrace: st);
      return [];
    }
  }

  // ─── User Posts (Other User's Profile) ────────────────────────────────────

  /// Fetches posts by a specific user that are visible to the current user.
  /// RLS filters automatically.
  Future<List<HerePost>> getUserPosts(String userId) async {
    if (_currentUserId == null) throw Exception('Not authenticated');

    try {
      final response = await _supabase
          .from('here_posts')
          .select('*, profile:profiles!user_id(username, avatar_url), here_pulses(user_id)')
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      final healedResponse = await _healExpiredUrls(response as List);

      return healedResponse.map((e) {
        final map = e as Map<String, dynamic>;
        map['current_user_id_context'] = _currentUserId;
        return HerePost.fromJson(map);
      }).toList();
    } catch (e, st) {
      developer.log('Failed to fetch user posts', name: 'HereRepository', error: e, stackTrace: st);
      return [];
    }
  }

  // ─── Delete Post ──────────────────────────────────────────────────────────

  /// Deletes a post and its photo from storage.
  Future<void> deletePost(String postId) async {
    final userId = _currentUserId;
    if (userId == null) throw Exception('Not authenticated');

    // Get the post to find the storage path
    final post = await _supabase
        .from('here_posts')
        .select('photo_url')
        .eq('id', postId)
        .eq('user_id', userId)
        .single();

    final photoUrl = post['photo_url'] as String;

    // Extract storage path from URL
    final storagePath = _extractStoragePath(photoUrl);
    if (storagePath != null) {
      try {
        await _supabase.storage.from(_bucket).remove([storagePath]);
      } catch (e) {
        developer.log('Failed to delete photo from storage', name: 'HereRepository', error: e);
      }
    }

    // Delete the post row (cascades to visibility_lists)
    await _supabase
        .from('here_posts')
        .delete()
        .eq('id', postId)
        .eq('user_id', userId);
  }

  // ─── Pulses ───────────────────────────────────────────────────────────────

  /// Toggles a pulse (like) on a specific post
  Future<void> togglePulse(String postId, bool isPulsing) async {
    final userId = _currentUserId;
    if (userId == null) throw Exception('Not authenticated');

    try {
      if (isPulsing) {
        await _supabase.from('here_pulses').insert({
          'post_id': postId,
          'user_id': userId,
        });
      } else {
        await _supabase
            .from('here_pulses')
            .delete()
            .eq('post_id', postId)
            .eq('user_id', userId);
      }
    } catch (e, st) {
      developer.log('Failed to toggle pulse', name: 'HereRepository', error: e, stackTrace: st);
      rethrow;
    }
  }

  // ─── Status Whisper ───────────────────────────────────────────────────────

  /// Update the current user's 24-hour status whisper in `profiles`.
  Future<void> updateStatusWhisper(String whisper) async {
    final userId = _currentUserId;
    if (userId == null) throw Exception('Not authenticated');

    await _supabase.from('profiles').update({
      'status_whisper': whisper,
      // Always store in UTC so the 24-hour expiry check is timezone-independent.
      'status_whisper_updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', userId);
  }

  /// Get status whisper and avatar info for a user: returns Map with 'status_whisper', 'updated_at', and 'avatar_url'.
  Future<Map<String, dynamic>> getStatusWhisper(String userId) async {
    try {
      final response = await _supabase
          .from('profiles')
          .select('status_whisper, status_whisper_updated_at, avatar_url')
          .eq('id', userId)
          .single();

      return {
        'status_whisper': response['status_whisper'] as String? ?? '',
        'updated_at': response['status_whisper_updated_at'] != null
            ? DateTime.tryParse(response['status_whisper_updated_at'] as String)
            : null,
        'avatar_url': response['avatar_url'] as String?,
      };
    } catch (e) {
      return {'status_whisper': '', 'updated_at': null, 'avatar_url': null};
    }
  }

  /// Uploads a new profile photo to Supabase storage 'avatars' bucket
  /// and updates the current user's profile with the public URL.
  Future<String> updateProfilePhoto(Uint8List imageBytes) async {
    final userId = _currentUserId;
    if (userId == null) throw Exception('Not authenticated');

    final storagePath = '$userId/avatar.jpg';

    // Upload / overwrite avatar image
    await _supabase.storage.from('avatars').uploadBinary(
          storagePath,
          imageBytes,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            upsert: true,
          ),
        );

    // Get public URL
    final publicUrl = _supabase.storage.from('avatars').getPublicUrl(storagePath);
    // Add timestamp query param to bypass client/CDN caching on update
    final urlWithTimestamp = '$publicUrl?t=${DateTime.now().millisecondsSinceEpoch}';

    await _supabase.from('profiles').update({
      'avatar_url': urlWithTimestamp,
    }).eq('id', userId);

    return urlWithTimestamp;
  }

  // ─── Time Capsule Flashback ───────────────────────────────────────────────

  /// Fetches an "On This Day" flashback post created on the same calendar
  /// date (month + day) in any prior year.
  Future<HerePost?> getTimeCapsulePost(String userId) async {
    try {
      // We want posts from the same month+day in earlier years.
      final now = DateTime.now().toUtc();
      // Build date range for today's month/day across all past years.
      // Strategy: fetch posts older than 1 year and filter by month+day client-side
      // (Supabase/PostgREST doesn't expose EXTRACT in filters directly).
      final oneYearAgo = DateTime.utc(now.year - 1, now.month, now.day);

      final posts = await _supabase
          .from('here_posts')
          .select('*, profile:profiles!user_id(username, avatar_url), here_pulses(user_id)')
          .eq('user_id', userId)
          .lte('created_at', oneYearAgo.toIso8601String())
          .order('created_at', ascending: false); // newest-first among candidates

      // Filter to the same calendar month + day (any year).
      final todayMonth = now.month;
      final todayDay = now.day;
      final matches = (posts as List).where((row) {
        final dt = DateTime.tryParse(row['created_at'] as String);
        if (dt == null) return false;
        return dt.month == todayMonth && dt.day == todayDay;
      }).toList();

      // Fall back to the most recent post from any past date if no exact match.
      final candidates = matches.isNotEmpty ? matches : (posts.isNotEmpty ? [posts.first] : []);

      if (candidates.isNotEmpty) {
        final map = Map<String, dynamic>.from(candidates.first as Map);
        map['current_user_id_context'] = _currentUserId;
        return HerePost.fromJson(map);
      }
    } catch (e) {
      developer.log('Failed to fetch time capsule post', name: 'HereRepository', error: e);
    }
    return null;
  }

  // ─── Daily Post Count ─────────────────────────────────────────────────────

  /// Returns how many posts the current user has created today (UTC date).
  Future<int> getTodayPostCount() async {
    final userId = _currentUserId;
    if (userId == null) throw Exception('Not authenticated');

    // Use UTC so the comparison matches Supabase's UTC-stored timestamps.
    final now = DateTime.now().toUtc();
    final todayStart = DateTime.utc(now.year, now.month, now.day);
    final tomorrowStart = todayStart.add(const Duration(days: 1));

    try {
      final response = await _supabase
          .from('here_posts')
          .select('id')
          .eq('user_id', userId)
          .gte('created_at', todayStart.toIso8601String())
          .lt('created_at', tomorrowStart.toIso8601String());

      return (response as List).length;
    } catch (e) {
      developer.log('Failed to get today post count', name: 'HereRepository', error: e);
      return 0;
    }
  }

  /// Returns the maximum daily post limit.
  int get maxDailyPosts => _maxDailyPosts;

  // ─── Helpers ──────────────────────────────────────────────────────────────

  /// Self-heals existing posts that were created with a 1-hour signed URL
  /// by generating a 10-year signed URL and updating the database.
  Future<List<dynamic>> _healExpiredUrls(List<dynamic> rows) async {
    final now = DateTime.now();
    for (var i = 0; i < rows.length; i++) {
      final map = Map<String, dynamic>.from(rows[i] as Map);
      final createdAt = DateTime.tryParse(map['created_at'] as String) ?? now;
      final url = map['photo_url'] as String;

      // If post is older than 50 minutes, and the URL is a signed URL, we refresh it just in case
      // it was an old 1-hour URL. (We use 50 minutes to be safe before the 60 min expiration).
      if (now.difference(createdAt).inMinutes > 50 && url.contains('/sign/')) {
        // To prevent refreshing 10-year URLs infinitely, check if the token length or a custom flag exists.
        // Actually, Supabase signed URLs have a `token` query param. The token itself contains the expiry.
        // Since we can't decode it client side easily, we can just look at a flag, OR we just do it once
        // and let the DB update persist it. Wait! If the DB updates, the next time we load, it will STILL
        // be > 50 minutes old and STILL contain `/sign/`. So we'd update it again and again.
        // Let's add a parameter `&healed=1` to the URL we store in the DB to mark it as a 10-year URL!
        if (!url.contains('healed=1')) {
          final path = _extractStoragePath(url);
          if (path != null) {
            try {
              final newUrl = await _supabase.storage
                  .from(_bucket)
                  .createSignedUrl(path, 60 * 60 * 24 * 365 * 10);
              final healedUrl = '$newUrl&healed=1';
              map['photo_url'] = healedUrl;
              rows[i] = map;
              // Fire-and-forget: update DB in background; failure is not critical.
              unawaited(
                _supabase.from('here_posts')
                    .update({'photo_url': healedUrl})
                    .eq('id', map['id'] as String)
                    .catchError((_) {}),
              );
            } catch (e) {
              developer.log('Failed to heal URL for post ${map['id']}', error: e);
            }
          }
        }
      }
    }
    return rows;
  }

  /// Extracts the storage path from a Supabase public URL.
  String? _extractStoragePath(String url) {
    try {
      final uri = Uri.parse(url);
      final segments = uri.pathSegments;
      // URL format: .../storage/v1/object/public/here-photos/userId/photoId.jpg
      final bucketIndex = segments.indexOf(_bucket);
      if (bucketIndex >= 0 && bucketIndex < segments.length - 1) {
        return segments.sublist(bucketIndex + 1).join('/');
      }
    } catch (_) {}
    return null;
  }
}
/ /   C o d e R a b b i t   A u d i t   T r i g g e r  
 