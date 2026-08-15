// HERE BLoC States

import 'package:equatable/equatable.dart';
import '../models/here_post.dart';

abstract class HereState extends Equatable {
  const HereState();
  @override
  List<Object?> get props => [];
}

class HereInitial extends HereState {
  const HereInitial();
}

class HereLoading extends HereState {
  const HereLoading();
}

/// Feed loaded successfully.
class HereFeedLoaded extends HereState {
  final List<HerePost> posts;
  const HereFeedLoaded({required this.posts});
  @override
  List<Object?> get props => [posts];
}

/// Current user's posts loaded (profile grid).
class HereMyPostsLoaded extends HereState {
  final List<HerePost> posts;
  final int todayCount;
  final int maxDaily;
  final String statusWhisper;
  final DateTime? statusWhisperUpdatedAt;
  final HerePost? timeCapsulePost;
  final String? avatarUrl;
  final String? username;

  const HereMyPostsLoaded({
    required this.posts,
    required this.todayCount,
    required this.maxDaily,
    this.statusWhisper = '',
    this.statusWhisperUpdatedAt,
    this.timeCapsulePost,
    this.avatarUrl,
    this.username,
  });

  HereMyPostsLoaded copyWith({
    List<HerePost>? posts,
    int? todayCount,
    int? maxDaily,
    String? statusWhisper,
    DateTime? statusWhisperUpdatedAt,
    HerePost? timeCapsulePost,
    String? avatarUrl,
    String? username,
  }) {
    return HereMyPostsLoaded(
      posts: posts ?? this.posts,
      todayCount: todayCount ?? this.todayCount,
      maxDaily: maxDaily ?? this.maxDaily,
      statusWhisper: statusWhisper ?? this.statusWhisper,
      statusWhisperUpdatedAt: statusWhisperUpdatedAt ?? this.statusWhisperUpdatedAt,
      timeCapsulePost: timeCapsulePost ?? this.timeCapsulePost,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      username: username ?? this.username,
    );
  }

  @override
  List<Object?> get props => [
        posts,
        todayCount,
        maxDaily,
        statusWhisper,
        statusWhisperUpdatedAt,
        timeCapsulePost,
        avatarUrl,
        username,
      ];
}

/// Another user's posts loaded.
class HereUserPostsLoaded extends HereState {
  final String userId;
  final List<HerePost> posts;
  final String statusWhisper;
  final DateTime? statusWhisperUpdatedAt;
  final String? avatarUrl;

  const HereUserPostsLoaded({
    required this.userId,
    required this.posts,
    this.statusWhisper = '',
    this.statusWhisperUpdatedAt,
    this.avatarUrl,
  });

  HereUserPostsLoaded copyWith({
    String? userId,
    List<HerePost>? posts,
    String? statusWhisper,
    DateTime? statusWhisperUpdatedAt,
    String? avatarUrl,
  }) {
    return HereUserPostsLoaded(
      userId: userId ?? this.userId,
      posts: posts ?? this.posts,
      statusWhisper: statusWhisper ?? this.statusWhisper,
      statusWhisperUpdatedAt: statusWhisperUpdatedAt ?? this.statusWhisperUpdatedAt,
      avatarUrl: avatarUrl ?? this.avatarUrl,
    );
  }

  @override
  List<Object?> get props => [
        userId,
        posts,
        statusWhisper,
        statusWhisperUpdatedAt,
        avatarUrl,
      ];
}

/// Post is being created (uploading).
class HerePostCreating extends HereState {
  const HerePostCreating();
}

/// Post was created successfully.
class HerePostCreated extends HereState {
  final HerePost post;
  const HerePostCreated(this.post);
  @override
  List<Object?> get props => [post];
}

class HereError extends HereState {
  final String message;
  const HereError(this.message);
  @override
  List<Object?> get props => [message];
}
