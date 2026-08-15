// HERE BLoC — manages feed, profile, and post CRUD

import 'dart:developer' as developer;
import 'dart:typed_data';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
import '../repository/here_repository.dart';
import '../models/here_post.dart';
import 'here_event.dart';
import 'here_state.dart';

class HereBloc extends Bloc<HereEvent, HereState> {
  final HereRepository _repo;

  HereBloc({required HereRepository repo})
      : _repo = repo,
        super(const HereInitial()) {
    on<HereFeedLoadRequested>(_onFeedLoad);
    on<HereMyPostsLoadRequested>(_onMyPostsLoad);
    on<HereUserPostsLoadRequested>(_onUserPostsLoad);
    on<HereCreatePost>(_onCreatePost);
    on<HereDeletePost>(_onDeletePost);
    on<HereStatusWhisperUpdated>(_onStatusWhisperUpdated);
    on<HereProfilePhotoUpdated>(_onProfilePhotoUpdated);
    on<HerePostPulsed>(_onPostPulsed);
  }

  Future<void> _onFeedLoad(
    HereFeedLoadRequested event,
    Emitter<HereState> emit,
  ) async {
    emit(const HereLoading());
    try {
      final posts = await _repo.getFeed();
      emit(HereFeedLoaded(posts: posts));
    } on PostgrestException catch (e) {
      emit(HereError(_extractSupabaseError(e)));
    } catch (e) {
      emit(HereError(_extractGenericError(e)));
    }
  }

  Future<void> _onMyPostsLoad(
    HereMyPostsLoadRequested event,
    Emitter<HereState> emit,
  ) async {
    emit(const HereLoading());
    try {
      final posts = await _repo.getMyPosts();
      final todayCount = await _repo.getTodayPostCount();

      String whisper = '';
      DateTime? whisperTime;
      String? avatarUrl;
      HerePost? timeCapsule;

      // Safe fetch for profile whisper and time capsule
      try {
        final currentUserId = _repo.currentUserId ?? (posts.isNotEmpty ? posts.first.userId : null);
        if (currentUserId != null) {
          final whisperData = await _repo.getStatusWhisper(currentUserId);
          whisper = whisperData['status_whisper'] as String? ?? '';
          whisperTime = whisperData['updated_at'] as DateTime?;
          avatarUrl = whisperData['avatar_url'] as String?;

          timeCapsule = await _repo.getTimeCapsulePost(currentUserId);
        }
      } catch (_) {}

      emit(HereMyPostsLoaded(
        posts: posts,
        todayCount: todayCount,
        maxDaily: _repo.maxDailyPosts,
        statusWhisper: whisper,
        statusWhisperUpdatedAt: whisperTime,
        timeCapsulePost: timeCapsule,
        avatarUrl: avatarUrl,
        username: _repo.currentUsername ??
            (posts.isNotEmpty ? posts.first.username : null),
      ));

    } on PostgrestException catch (e) {
      emit(HereError(_extractSupabaseError(e)));
    } catch (e) {
      emit(HereError(_extractGenericError(e)));
    }
  }

  Future<void> _onUserPostsLoad(
    HereUserPostsLoadRequested event,
    Emitter<HereState> emit,
  ) async {
    emit(const HereLoading());
    try {
      final posts = await _repo.getUserPosts(event.userId);

      String whisper = '';
      DateTime? whisperTime;
      String? avatarUrl;
      try {
        final whisperData = await _repo.getStatusWhisper(event.userId);
        whisper = whisperData['status_whisper'] as String? ?? '';
        whisperTime = whisperData['updated_at'] as DateTime?;
        avatarUrl = whisperData['avatar_url'] as String?;
      } catch (_) {}

      emit(HereUserPostsLoaded(
        userId: event.userId,
        posts: posts,
        statusWhisper: whisper,
        statusWhisperUpdatedAt: whisperTime,
        avatarUrl: avatarUrl,
      ));
    } on PostgrestException catch (e) {
      emit(HereError(_extractSupabaseError(e)));
    } catch (e) {
      emit(HereError(_extractGenericError(e)));
    }
  }

  Future<void> _onStatusWhisperUpdated(
    HereStatusWhisperUpdated event,
    Emitter<HereState> emit,
  ) async {
    try {
      await _repo.updateStatusWhisper(event.whisper);
      add(const HereMyPostsLoadRequested());
    } catch (e) {
      emit(HereError(_extractGenericError(e)));
    }
  }

  Future<void> _onProfilePhotoUpdated(
    HereProfilePhotoUpdated event,
    Emitter<HereState> emit,
  ) async {
    try {
      await _repo.updateProfilePhoto(Uint8List.fromList(event.photoBytes));
      add(const HereMyPostsLoadRequested());
    } catch (e) {
      emit(HereError(_extractGenericError(e)));
    }
  }

  Future<void> _onCreatePost(
    HereCreatePost event,
    Emitter<HereState> emit,
  ) async {
    emit(const HerePostCreating());
    try {
      final post = await _repo.createPost(
        photoBytes: Uint8List.fromList(event.photoBytes),
        caption: event.caption,
        visibility: event.visibility,
        visibilityList: event.visibilityList,
      );
      emit(HerePostCreated(post));
    } on PostgrestException catch (e) {
      final msg = e.message.toLowerCase();
      if (msg.contains('daily post limit')) {
        emit(const HereError('Daily post limit reached. You can only post 5 photos per day.'));
      } else {
        emit(HereError(_extractSupabaseError(e)));
      }
    } catch (e) {
      emit(HereError(_extractGenericError(e)));
    }
  }

  Future<void> _onDeletePost(
    HereDeletePost event,
    Emitter<HereState> emit,
  ) async {
    try {
      await _repo.deletePost(event.postId);
      // Reload whatever view we were on
      add(const HereMyPostsLoadRequested());
    } on PostgrestException catch (e) {
      emit(HereError(_extractSupabaseError(e)));
    } catch (e) {
      emit(HereError(_extractGenericError(e)));
    }
  }

  Future<void> _onPostPulsed(
    HerePostPulsed event,
    Emitter<HereState> emit,
  ) async {
    final currentState = state;

    // Helper to update a post list
    List<HerePost> updatePosts(List<HerePost> posts) {
      return posts.map((post) {
        if (post.id == event.postId) {
          return post.copyWith(
            pulseCount: event.isPulsing ? post.pulseCount + 1 : post.pulseCount - 1,
            isPulsedByMe: event.isPulsing,
          );
        }
        return post;
      }).toList();
    }

    // Optimistically update the UI based on the current state
    if (currentState is HereFeedLoaded) {
      emit(HereFeedLoaded(posts: updatePosts(currentState.posts)));
    } else if (currentState is HereMyPostsLoaded) {
      emit(currentState.copyWith(posts: updatePosts(currentState.posts)));
    } else if (currentState is HereUserPostsLoaded) {
      emit(currentState.copyWith(posts: updatePosts(currentState.posts)));
    }

    // Hit the database
    try {
      await _repo.togglePulse(event.postId, event.isPulsing);
    } catch (e) {
      // Revert or log error
      developer.log('Failed to toggle pulse', name: 'HereBloc', error: e);
    }
  }

  String _extractSupabaseError(PostgrestException e) {
    final code = e.code ?? '';
    final msg = e.message.toLowerCase();

    if (msg.contains('daily post limit') || code == 'P0001') {
      return 'Daily post limit reached. You can only post 5 photos per day.';
    }
    if (code == '23505' || msg.contains('duplicate') || msg.contains('unique')) {
      return 'This action has already been performed.';
    }
    if (code == '23503' || msg.contains('foreign key')) {
      return 'Related data was not found. Please refresh and try again.';
    }
    if (code == '42501' || msg.contains('permission') || msg.contains('policy')) {
      return 'You do not have permission to perform this action.';
    }
    if (msg.contains('network') || msg.contains('connection') || msg.contains('timeout')) {
      return 'No internet connection. Please check your network and try again.';
    }
    return 'Something went wrong. Please try again.';
  }

  String _extractGenericError(Object e) {
    final raw = e.toString();
    if (raw.contains('SocketException') || raw.contains('Failed host lookup')) {
      return 'No internet connection. Please check your network and try again.';
    }
    if (raw.contains('TimeoutException')) {
      return 'Request timed out. Please try again.';
    }
    if (raw.contains('daily post limit') || raw.contains('Daily post limit')) {
      return 'Daily post limit reached. You can only post 5 photos per day.';
    }
    return 'Something went wrong. Please try again.';
  }
}
