enum AuthProviderType {
  email('Email'),
  google('Google'),
  apple('Apple');

  const AuthProviderType(this.label);
  final String label;

  static AuthProviderType fromName(String? value) {
    switch (value) {
      case 'google':
        return AuthProviderType.google;
      case 'apple':
        return AuthProviderType.apple;
      default:
        return AuthProviderType.email;
    }
  }
}

class UserAccount {
  const UserAccount({
    required this.id,
    required this.email,
    required this.displayName,
    required this.provider,
    required this.createdAt,
  });

  final String id;
  final String email;
  final String displayName;
  final AuthProviderType provider;
  final DateTime createdAt;

  String get firstName {
    final parts = displayName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    return parts.isEmpty ? email.split('@').first : parts.first;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'displayName': displayName,
        'provider': provider.name,
        'createdAt': createdAt.toIso8601String(),
      };

  factory UserAccount.fromJson(Map<String, dynamic> json) => UserAccount(
        id: json['id']?.toString() ?? '',
        email: json['email']?.toString() ?? '',
        displayName: json['displayName']?.toString() ?? 'Family Cook',
        provider: AuthProviderType.fromName(json['provider']?.toString()),
        createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
      );
}
