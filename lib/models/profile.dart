class Profile {
  final String username;
  final DateTime createdAt;
  final String? profileImageUrl;

  Profile({
    required this.username,
    required this.createdAt,
    this.profileImageUrl,
  });

  factory Profile.fromMap(Map<String, dynamic> map) {
    return Profile(
      username: map['username'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      profileImageUrl: map['profile_image_url'] as String?,
    );
  }
}
