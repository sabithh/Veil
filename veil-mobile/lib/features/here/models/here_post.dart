// HERE Post Model

class HerePost {
  final String id;
  final String userId;
  final String username;
  final String? userAvatarUrl;
  final String photoUrl;
  final String caption;
  final String visibility; // 'all' | 'list'
  final List<String> visibilityList; // user IDs when visibility='list'
  final int pulseCount;
  final bool isPulsedByMe;
  final DateTime createdAt;

  const HerePost({
    required this.id,
    required this.userId,
    required this.username,
    this.userAvatarUrl,
    required this.photoUrl,
    required this.caption,
    required this.visibility,
    this.visibilityList = const [],
    this.pulseCount = 0,
    this.isPulsedByMe = false,
    required this.createdAt,
  });

  factory HerePost.fromJson(Map<String, dynamic> json) {
    final profile = json['profile'] as Map<String, dynamic>?;
    final visListRaw = json['here_visibility_lists'] as List<dynamic>?;
    final pulsesRaw = json['here_pulses'] as List<dynamic>?;

    final pulses = pulsesRaw?.map((e) => e as Map<String, dynamic>).toList() ?? [];
    final currentUserId = json['current_user_id_context'] as String?; // Requires injecting the user ID to check isPulsedByMe, or we just check if it's there.
    // Actually, in the repository we can inject `current_user_id_context` into the json before calling fromJson.

    return HerePost(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      username: profile?['username'] as String? ?? '',
      // Note: empty string means profile data was not available (RLS block or
      // missing row). The UI should render this as an anonymous placeholder.
      userAvatarUrl: profile?['avatar_url'] as String?,
      photoUrl: json['photo_url'] as String,
      caption: json['caption'] as String? ?? '',
      visibility: json['visibility'] as String? ?? 'all',
      visibilityList: visListRaw
              ?.map((e) =>
                  (e as Map<String, dynamic>)['allowed_user_id'] as String)
              .toList() ??
          const [],
      pulseCount: pulses.length,
      isPulsedByMe: currentUserId != null 
          ? pulses.any((p) => p['user_id'] == currentUserId)
          : false,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toInsertJson() => {
        'user_id': userId,
        'photo_url': photoUrl,
        'caption': caption,
        'visibility': visibility,
      };

  HerePost copyWith({
    String? id,
    String? userId,
    String? username,
    String? userAvatarUrl,
    String? photoUrl,
    String? caption,
    String? visibility,
    List<String>? visibilityList,
    int? pulseCount,
    bool? isPulsedByMe,
    DateTime? createdAt,
  }) {
    return HerePost(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      username: username ?? this.username,
      userAvatarUrl: userAvatarUrl ?? this.userAvatarUrl,
      photoUrl: photoUrl ?? this.photoUrl,
      caption: caption ?? this.caption,
      visibility: visibility ?? this.visibility,
      visibilityList: visibilityList ?? this.visibilityList,
      pulseCount: pulseCount ?? this.pulseCount,
      isPulsedByMe: isPulsedByMe ?? this.isPulsedByMe,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() => 'HerePost($id, $username, ${caption.length > 20 ? '${caption.substring(0, 20)}...' : caption})';
}
