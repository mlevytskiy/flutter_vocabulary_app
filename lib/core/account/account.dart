/// What a person told the app they are (account-login, owner 2026-11-30).
enum AccountRole { student, teacher }

/// The signed-in person's account, as the Worker's `/auth/*` routes answer it
/// (account-login, owner 2026-11-30). Not stored in Isar: the app keeps the
/// last answer as JSON in the preferences, so the Account screen shows it
/// offline too.
class Account {
  const Account({
    required this.id,
    required this.username,
    this.email,
    required this.name,
    required this.role,
    required this.hasPassword,
    this.googleEmail,
  });

  final String id;

  /// Signs in with it; unique ignoring case (owner, 2026-11-30).
  final String username;

  /// Null when the person gave none: the email is optional (owner, 2026-11-30).
  final String? email;
  final String name;
  final AccountRole role;

  /// Signs in with email + password (false: Google only).
  final bool hasPassword;

  /// The connected Google account's email; null while none is connected.
  final String? googleEmail;

  bool get googleConnected => googleEmail != null;

  /// Null when [json] is not an account.
  static Account? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'], email = json['email'], name = json['name'];
    final username = json['username'];
    final role = AccountRole.values.where((r) => r.name == json['role']);
    if (id is! String ||
        username is! String ||
        (email != null && email is! String) ||
        name is! String ||
        role.isEmpty) {
      return null;
    }
    final google = json['google'];
    final googleEmail = google is Map && google['connected'] == true
        ? (google['email'] as String? ?? email as String? ?? '')
        : null;
    return Account(
      id: id,
      username: username,
      email: email as String?,
      name: name,
      role: role.first,
      hasPassword: json['hasPassword'] == true,
      googleEmail: googleEmail,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'username': username,
        'email': email,
        'name': name,
        'role': role.name,
        'hasPassword': hasPassword,
        'google': {'connected': googleConnected, 'email': googleEmail},
      };
}
