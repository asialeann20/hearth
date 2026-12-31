import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/user_account.dart';
import 'auth_service.dart';

/// Production Firebase Authentication service supporting Email/Password,
/// Google Sign-In, and Sign in with Apple.
class FirebaseAuthService extends AuthService {
  FirebaseAuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;
  StreamSubscription<User?>? _sub;
  UserAccount? _currentUser;
  bool _isLoaded = false;

  @override
  bool get isLoaded => _isLoaded;

  @override
  bool get isCloudConnected => true;

  @override
  UserAccount? get currentUser => _currentUser;

  UserAccount _mapUser(User user) {
    final providers = user.providerData.map((p) => p.providerId).toList();
    AuthProviderType type = AuthProviderType.email;
    if (providers.contains('apple.com')) {
      type = AuthProviderType.apple;
    } else if (providers.contains('google.com')) {
      type = AuthProviderType.google;
    }
    final name = (user.displayName?.trim().isNotEmpty ?? false)
        ? user.displayName!.trim()
        : (user.email?.split('@').first ?? 'Family Cook');
    return UserAccount(
      id: user.uid,
      email: user.email ?? '',
      displayName: name,
      provider: type,
      createdAt: user.metadata.creationTime ?? DateTime.now(),
    );
  }

  String _friendlyError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-not-found':
      case 'invalid-credential':
      case 'wrong-password':
        return 'Incorrect email or password. Please try again.';
      case 'email-already-in-use':
        return 'An account with this email already exists. Try signing in.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'popup-closed-by-user':
      case 'cancelled-popup-request':
        return 'Sign-in window was closed before completing.';
      case 'popup-blocked':
        return 'Pop-up was blocked by your browser. Please allow pop-ups and try again.';
      case 'operation-not-allowed':
        return 'This sign-in provider is not enabled in Firebase Console yet.';
      case 'unauthorized-domain':
        return 'This domain is not authorized in Firebase Authentication → Settings → Authorized domains.';
      default:
        return e.message ?? 'Sign-in failed (${e.code}). Please try again.';
    }
  }

  @override
  Future<void> load() async {
    final initial = _auth.currentUser;
    _currentUser = initial != null ? _mapUser(initial) : null;
    _isLoaded = true;
    notifyListeners();

    await _sub?.cancel();
    _sub = _auth.authStateChanges().listen((user) {
      final mapped = user != null ? _mapUser(user) : null;
      if (_currentUser?.id != mapped?.id ||
          _currentUser?.displayName != mapped?.displayName ||
          _currentUser?.email != mapped?.email) {
        _currentUser = mapped;
        notifyListeners();
      }
    });
  }

  @override
  Future<AuthResult> signUpWithEmail({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final cleanName = displayName.trim();
    if (cleanName.isEmpty) {
      return const AuthResult.error('Please enter your name.');
    }
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user;
      if (user == null) {
        return const AuthResult.error('Account creation failed. Please try again.');
      }
      await user.updateDisplayName(cleanName);
      await user.reload();
      final refreshed = _auth.currentUser ?? user;
      _currentUser = _mapUser(refreshed);
      notifyListeners();
      return AuthResult.ok(_currentUser!);
    } on FirebaseAuthException catch (e) {
      return AuthResult.error(_friendlyError(e));
    } catch (e) {
      return AuthResult.error('Could not create account: $e');
    }
  }

  @override
  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user;
      if (user == null) {
        return const AuthResult.error('Sign-in failed. Please try again.');
      }
      _currentUser = _mapUser(user);
      notifyListeners();
      return AuthResult.ok(_currentUser!);
    } on FirebaseAuthException catch (e) {
      return AuthResult.error(_friendlyError(e));
    } catch (e) {
      return AuthResult.error('Could not sign in: $e');
    }
  }

  @override
  Future<AuthResult> sendPasswordReset(String email) async {
    final clean = email.trim();
    if (clean.isEmpty) {
      return const AuthResult.error('Enter your email address above first.');
    }
    try {
      await _auth.sendPasswordResetEmail(email: clean);
      return const AuthResult.error('Password reset email sent! Check your inbox.');
    } on FirebaseAuthException catch (e) {
      return AuthResult.error(_friendlyError(e));
    } catch (e) {
      return AuthResult.error('Could not send reset email: $e');
    }
  }

  @override
  Future<AuthResult> signInWithGoogle({String? previewEmail, String? previewName}) async {
    try {
      final provider = GoogleAuthProvider()..addScope('email');
      final cred = kIsWeb
          ? await _auth.signInWithPopup(provider)
          : await _auth.signInWithProvider(provider);
      final user = cred.user;
      if (user == null) {
        return const AuthResult.error('Google sign-in was cancelled.');
      }
      _currentUser = _mapUser(user);
      notifyListeners();
      return AuthResult.ok(_currentUser!);
    } on FirebaseAuthException catch (e) {
      return AuthResult.error(_friendlyError(e));
    } catch (e) {
      return AuthResult.error('Could not sign in with Google: $e');
    }
  }

  @override
  Future<AuthResult> signInWithApple({String? previewEmail, String? previewName}) async {
    try {
      final provider = OAuthProvider('apple.com')
        ..addScope('email')
        ..addScope('name');
      final cred = kIsWeb
          ? await _auth.signInWithPopup(provider)
          : await _auth.signInWithProvider(provider);
      final user = cred.user;
      if (user == null) {
        return const AuthResult.error('Apple sign-in was cancelled.');
      }
      _currentUser = _mapUser(user);
      notifyListeners();
      return AuthResult.ok(_currentUser!);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'operation-not-allowed') {
        return const AuthResult.error(
          'Sign in with Apple isn’t turned on yet — enable it in Firebase Console once your Apple Developer ID is approved.',
        );
      }
      return AuthResult.error(_friendlyError(e));
    } catch (e) {
      return AuthResult.error('Could not sign in with Apple: $e');
    }
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    _currentUser = null;
    notifyListeners();
  }

  @override
  Future<AuthResult> deleteAccount() async {
    final user = _auth.currentUser;
    final mapped = _currentUser;
    if (user == null || mapped == null) {
      return const AuthResult.error('No account is currently signed in.');
    }
    try {
      await user.delete();
      _currentUser = null;
      notifyListeners();
      return AuthResult.ok(mapped);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        return const AuthResult.error(
          'For security, please sign out, sign back in, and then delete your account.',
        );
      }
      return AuthResult.error(_friendlyError(e));
    } catch (e) {
      return AuthResult.error('Could not delete account: $e');
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
