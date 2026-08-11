// HERE BLoC Events

import 'package:equatable/equatable.dart';

abstract class HereEvent extends Equatable {
  const HereEvent();
  @override
  List<Object?> get props => [];
}

/// Load the HERE feed (friends' posts visible to current user).
class HereFeedLoadRequested extends HereEvent {
  const HereFeedLoadRequested();
}

/// Load the current user's posts for their profile grid.
class HereMyPostsLoadRequested extends HereEvent {
  const HereMyPostsLoadRequested();
}

/// Load a specific user's posts (for viewing someone else's profile).
class HereUserPostsLoadRequested extends HereEvent {
  final String userId;
  const HereUserPostsLoadRequested(this.userId);
  @override
  List<Object?> get props => [userId];
}

/// Create a new post with the given photo bytes, caption, and visibility.
class HereCreatePost extends HereEvent {
  final List<int> photoBytes;
  final String caption;
  final String visibility;
  final List<String> visibilityList;
  const HereCreatePost({
    required this.photoBytes,
    required this.caption,
    required this.visibility,
    this.visibilityList = const [],
  });
  @override
  List<Object?> get props => [caption, visibility, visibilityList];
}

/// Delete a post by its ID.
class HereDeletePost extends HereEvent {
  final String postId;
  const HereDeletePost(this.postId);
  @override
  List<Object?> get props => [postId];
}

/// Update status whisper for current user.
class HereStatusWhisperUpdated extends HereEvent {
  final String whisper;
  const HereStatusWhisperUpdated(this.whisper);
  @override
  List<Object?> get props => [whisper];
}

/// Update profile photo for current user.
class HereProfilePhotoUpdated extends HereEvent {
  final List<int> photoBytes;
  const HereProfilePhotoUpdated(this.photoBytes);
  @override
  List<Object?> get props => [photoBytes];
}

/// Toggle pulse (like) on a post.
class HerePostPulsed extends HereEvent {
  final String postId;
  final bool isPulsing;
  const HerePostPulsed(this.postId, {required this.isPulsing});
  @override
  List<Object?> get props => [postId, isPulsing];
}


