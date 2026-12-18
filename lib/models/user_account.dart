/// Represents a locally registered grower/user account in Tomatic.
class UserAccount {
  final String id;
  final String fullName;
  final String username;
  final String email;
  final String? farmName;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Creates the locally stored profile for a grower.
  const UserAccount({
    required this.id,
    required this.fullName,
    this.username = '',
    this.email = '',
    this.farmName,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Returns the user's first name for friendly dashboard greetings.
  String get firstName {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return 'Grower';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  /// Returns 1-2 uppercase initials for avatar badges.
  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'T';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  /// Creates an account model from a row in the local users table.
  factory UserAccount.fromDbMap(Map<String, Object?> map) {
    return UserAccount(
      id: map['id'] as String,
      fullName: (map['full_name'] as String?) ?? '',
      username: (map['username'] as String?) ?? (map['email'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
      farmName: map['farm_name'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (map['created_at'] as int?) ?? 0,
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        (map['updated_at'] as int?) ?? 0,
      ),
    );
  }
}
