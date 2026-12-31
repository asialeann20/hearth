import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_account.dart';

class AuthResult {
  const AuthResult._({
    required this.success,
    this.user,
    this.errorMessage,
  });

  const AuthResult.ok(UserAccount user) : this._(success: true, user: user);
  const AuthResult.error(String message) : this._(success: false, errorMessage: message);

  final bool success;
  final UserAccount? user;
  final String? errorMessage;
}

/// Configuration flag for connecting Firebase / Supabase later.
/// See `docs/CLOUD_AUTH_SETUP.md` for step-by-step instructions.
abstract final class CloudBackendConfig {
  static const bool isConnected = true;
  static const String providerName = 'Firebase';
}

/// Authentication interface implemented by [LocalAuthService] today
/// and ready to swap for a cloud implementation (Firebase Auth) once connected.
abstract class AuthService extends ChangeNotifier {
  bool get isLoaded;
  bool get isCloudConnected;
  UserAccount? get currentUser;

  Future<void> load();
  Future<AuthResult> signUpWithEmail({
    required String displayName,
    required String email,
    required String password,
  });
  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  });
  Future<AuthResult> sendPasswordReset(String email);
  Future<AuthResult> signInWithGoogle({String? previewEmail, String? previewName});
  Future<AuthResult> signInWithApple({String? previewEmail, String? previewName});
  Future<void> signOut();
  Future<AuthResult> deleteAccount();
}

/// On-device account store with salted SHA-256 password hashes so sign-up,
/// sign-in, isolated per-user cookbooks, and invite codes work end-to-end
/// before cloud OAuth keys are connected.
class LocalAuthService extends AuthService {
  static const _usersKey = 'kin_local_users_v1';
  static const _sessionUserIdKey = 'kin_active_user_id_v1';

  final List<_StoredCredential> _accounts = [];
  UserAccount? _currentUser;
  bool _isLoaded = false;

  @override
  bool get isLoaded => _isLoaded;

  @override
  bool get isCloudConnected => CloudBackendConfig.isConnected;

  @override
  UserAccount? get currentUser => _currentUser;

  String _generateSalt() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return base64Url.encode(bytes);
  }

  String _hashPassword(String password, String salt) {
    final bytes = utf8.encode('$salt::$password');
    return sha256.convert(bytes).toString();
  }

  String _normalizeEmail(String email) => email.trim().toLowerCase();

  bool _isValidEmail(String email) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);

  @override
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawUsers = prefs.getString(_usersKey);
      if (rawUsers != null && rawUsers.isNotEmpty) {
        final decoded = jsonDecode(rawUsers);
        if (decoded is List) {
          _accounts
            ..clear()
            ..addAll(
              decoded
                  .whereType<Map<String, dynamic>>()
                  .map(_StoredCredential.fromJson),
            );
        }
      }

      final activeId = prefs.getString(_sessionUserIdKey);
      if (activeId != null && activeId.isNotEmpty) {
        for (final entry in _accounts) {
          if (entry.account.id == activeId) {
            _currentUser = entry.account;
            break;
          }
        }
      }
    } catch (_) {
      _accounts.clear();
      _currentUser = null;
    }
    _isLoaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _usersKey,
      jsonEncode(_accounts.map((e) => e.toJson()).toList()),
    );
    if (_currentUser != null) {
      await prefs.setString(_sessionUserIdKey, _currentUser!.id);
    } else {
      await prefs.remove(_sessionUserIdKey);
    }
  }

  String _makeUserId() {
    final rng = Random.secure();
    final suffix = List.generate(6, (_) => rng.nextInt(16).toRadixString(16)).join();
    return 'usr-${DateTime.now().microsecondsSinceEpoch}-$suffix';
  }

  @override
  Future<AuthResult> signUpWithEmail({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final cleanName = displayName.trim();
    final cleanEmail = _normalizeEmail(email);

    if (cleanName.isEmpty) {
      return const AuthResult.error('Please enter your name.');
    }
    if (!_isValidEmail(cleanEmail)) {
      return const AuthResult.error('Please enter a valid email address.');
    }
    if (password.length < 6) {
      return const AuthResult.error('Password must be at least 6 characters.');
    }
    if (_accounts.any((e) => e.account.email == cleanEmail)) {
      return const AuthResult.error('An account with this email already exists. Try signing in.');
    }

    final salt = _generateSalt();
    final account = UserAccount(
      id: _makeUserId(),
      email: cleanEmail,
      displayName: cleanName,
      provider: AuthProviderType.email,
      createdAt: DateTime.now(),
    );
    _accounts.add(
      _StoredCredential(
        account: account,
        passwordHash: _hashPassword(password, salt),
        salt: salt,
      ),
    );
    _currentUser = account;
    await _persist();
    notifyListeners();
    return AuthResult.ok(account);
  }

  @override
  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final cleanEmail = _normalizeEmail(email);
    if (!_isValidEmail(cleanEmail)) {
      return const AuthResult.error('Please enter a valid email address.');
    }
    if (password.isEmpty) {
      return const AuthResult.error('Please enter your password.');
    }

    _StoredCredential? matched;
    for (final entry in _accounts) {
      if (entry.account.email == cleanEmail) {
        matched = entry;
        break;
      }
    }
    if (matched == null) {
      return const AuthResult.error('No account found for that email on this device.');
    }
    if (matched.account.provider != AuthProviderType.email) {
      return AuthResult.error(
        'This email uses ${matched.account.provider.label} Sign-In. Use the ${matched.account.provider.label} button above.',
      );
    }

    final expected = _hashPassword(password, matched.salt);
    if (expected != matched.passwordHash) {
      return const AuthResult.error('Incorrect password. Please try again.');
    }

    _currentUser = matched.account;
    await _persist();
    notifyListeners();
    return AuthResult.ok(matched.account);
  }

  @override
  Future<AuthResult> sendPasswordReset(String email) async {
    final cleanEmail = _normalizeEmail(email);
    if (!_isValidEmail(cleanEmail)) {
      return const AuthResult.error('Please enter a valid email address first.');
    }
    return AuthResult.error(
      'Password reset emails activate once cloud auth (Firebase) is connected. See docs/CLOUD_AUTH_SETUP.md.',
    );
  }

  Future<AuthResult> _signInWithSocialProvider({
    required AuthProviderType provider,
    String? previewEmail,
    String? previewName,
  }) async {
    final cleanEmail = _normalizeEmail(
      previewEmail ?? '${provider.name}.preview@kin.local',
    );
    final cleanName = (previewName?.trim().isNotEmpty ?? false)
        ? previewName!.trim()
        : '${provider.label} User';

    if (!_isValidEmail(cleanEmail)) {
      return const AuthResult.error('Please enter a valid email address.');
    }

    for (final entry in _accounts) {
      if (entry.account.email == cleanEmail && entry.account.provider == provider) {
        _currentUser = entry.account;
        await _persist();
        notifyListeners();
        return AuthResult.ok(entry.account);
      }
    }

    final account = UserAccount(
      id: _makeUserId(),
      email: cleanEmail,
      displayName: cleanName,
      provider: provider,
      createdAt: DateTime.now(),
    );
    _accounts.add(_StoredCredential(account: account, passwordHash: '', salt: ''));
    _currentUser = account;
    await _persist();
    notifyListeners();
    return AuthResult.ok(account);
  }

  @override
  Future<AuthResult> signInWithGoogle({String? previewEmail, String? previewName}) =>
      _signInWithSocialProvider(
        provider: AuthProviderType.google,
        previewEmail: previewEmail,
        previewName: previewName,
      );

  @override
  Future<AuthResult> signInWithApple({String? previewEmail, String? previewName}) =>
      _signInWithSocialProvider(
        provider: AuthProviderType.apple,
        previewEmail: previewEmail,
        previewName: previewName,
      );

  @override
  Future<void> signOut() async {
    _currentUser = null;
    await _persist();
    notifyListeners();
  }

  @override
  Future<AuthResult> deleteAccount() async {
    final user = _currentUser;
    if (user == null) {
      return const AuthResult.error('No account is currently signed in.');
    }
    _accounts.removeWhere((e) => e.account.id == user.id);
    _currentUser = null;
    await _persist();
    notifyListeners();
    return AuthResult.ok(user);
  }
}

class _StoredCredential {
  const _StoredCredential({
    required this.account,
    required this.passwordHash,
    required this.salt,
  });

  final UserAccount account;
  final String passwordHash;
  final String salt;

  Map<String, dynamic> toJson() => {
        'account': account.toJson(),
        'passwordHash': passwordHash,
        'salt': salt,
      };

  factory _StoredCredential.fromJson(Map<String, dynamic> json) => _StoredCredential(
        account: UserAccount.fromJson(
          (json['account'] as Map<String, dynamic>?) ?? const {},
        ),
        passwordHash: json['passwordHash']?.toString() ?? '',
        salt: json['salt']?.toString() ?? '',
      );
}
