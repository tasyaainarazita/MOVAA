/// Profil pengguna MOVA. Hanya data seperlunya (tidak mengumpulkan data pribadi
/// yang tidak dibutuhkan).
class UserProfile {
  const UserProfile({
    required this.email,
    required this.nickname,
    this.avatarId = 0,
    this.createdAt,
  });

  final String email;
  final String nickname;

  /// Indeks avatar bawaan (0..n). Tidak ada unggah foto untuk menjaga privasi.
  final int avatarId;
  final DateTime? createdAt;

  String get initials {
    final n = nickname.trim();
    if (n.isEmpty) return email.isNotEmpty ? email[0].toUpperCase() : '?';
    final parts = n.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  UserProfile copyWith({String? nickname, int? avatarId}) => UserProfile(
        email: email,
        nickname: nickname ?? this.nickname,
        avatarId: avatarId ?? this.avatarId,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'email': email,
        'nickname': nickname,
        'avatarId': avatarId,
        'createdAt': createdAt?.toIso8601String(),
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        email: json['email'] as String,
        nickname: (json['nickname'] as String?) ?? '',
        avatarId: (json['avatarId'] as num?)?.toInt() ?? 0,
        createdAt: json['createdAt'] == null
            ? null
            : DateTime.tryParse(json['createdAt'] as String),
      );
}
