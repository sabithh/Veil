// Veil Auth Repository
// Handles registration, login, and session management.

import 'dart:developer' as developer;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/crypto/key_manager.dart';
import '../../../core/storage/secure_storage.dart';

const _googleWebClientId = String.fromEnvironment(
  'GOOGLE_WEB_CLIENT_ID',
  defaultValue: '',
);

const _emailRedirectTo = String.fromEnvironment(
  'SUPABASE_EMAIL_REDIRECT_TO',
  defaultValue: 'veil://login-callback',
);

class AuthRepository {
  final SupabaseClient _supabase;
  final KeyManager _keyManager;
  final VeilSecureStorage _secureStorage;

  AuthRepository({
    required SupabaseClient supabase,
    required KeyManager keyManager,
    required VeilSecureStorage secureStorage,
  })  : _supabase = supabase,
        _keyManager = keyManager,
        _secureStorage = secureStorage;

  // ─── Register ─────────────────────────────────────────────────────────────────

  Future<AuthResult> register(String username, String email, String password) async {
    // Generate keypair FIRST — private key never leaves device
    final publicKey = await _keyManager.generateAndStoreKeypair();

    final normalizedEmail = _normalizeEmail(email);
    final emailRedirectTo = _normalizeEmailRedirectTo();

    // If the account already exists and credentials are correct,
    // sign in directly to avoid repeated sign-up email sends.
    try {
      final existingAuth = await _supabase.auth.signInWithPassword(
        email: normalizedEmail,
        password: password,
      );

      if (existingAuth.user != null && existingAuth.session != null) {
        await _ensureProfile(
          userId: existingAuth.user!.id,
          username: username,
          publicKey: publicKey,
        );

        await _persistSession(existingAuth.user!.id, username, publicKey);

        return AuthResult(
          userId: existingAuth.user!.id,
          username: username,
          publicKey: publicKey,
          token: existingAuth.session!.accessToken,
        );
      }
    } on AuthException catch (e) {
      final message = e.message.toLowerCase();
      final code = e.code ?? '';

      final canAttemptSignUp =
          message.contains('invalid login credentials') ||
          message.contains('user not found') ||
          code == 'invalid_credentials' ||
          code == 'user_not_found';

      if (canAttemptSignUp) {
        // Continue to sign-up path for new accounts.
      } else {
        // Existing account states (like email_not_confirmed) should not trigger
        // another sign-up email attempt.
        rethrow;
      }
    }

    final authResponse = await _supabase.auth.signUp(
      email: normalizedEmail,
      password: password,
      emailRedirectTo: emailRedirectTo,
    );

    if (authResponse.user == null) {
      throw Exception('Registration failed.');
    }

    // With email confirmation enabled, Supabase may not return a session yet.
    // In that case user should verify email, then sign in.
    if (authResponse.session == null) {
      throw Exception(
        'Account created. Check your email to confirm your account, then sign in.',
      );
    }

    await _ensureProfile(
      userId: authResponse.user!.id,
      username: username,
      publicKey: publicKey,
    );

    final token = authResponse.session!.accessToken;
    await _persistSession(authResponse.user!.id, username, publicKey);

    return AuthResult(
      userId: authResponse.user!.id,
      username: username,
      publicKey: publicKey,
      token: token,
    );
  }

  // ─── Login ────────────────────────────────────────────────────────────────────

  Future<AuthResult> login(String identifier, String password) async {
    final email = _identifierToEmail(identifier);

    final authResponse = await _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );

    if (authResponse.user == null) {
      throw Exception('Login failed.');
    }

    // Fetch profile (or backfill it for legacy/incomplete sign-ups).
    final profile = await _supabase
        .from('profiles')
        .select()
        .eq('id', authResponse.user!.id)
        .maybeSingle();

    final token = authResponse.session!.accessToken;
    var username = _emailToUsername(email);
    // Local keypair is authoritative — private key never leaves the device.
    // Always derive publicKey from the local keypair so signing and the DB stay in sync.
    final publicKey = await _keyManager.getOrGeneratePublicKey();

    if (profile == null) {
      await _ensureProfile(
        userId: authResponse.user!.id,
        username: username,
        publicKey: publicKey,
      );
    } else {
      final profileUsername = profile['username'] as String?;
      if (profileUsername != null && profileUsername.trim().isNotEmpty) {
        username = profileUsername;
      }
      // Sync local key to DB if they diverge (e.g. reinstall, new device).
      // Friends fetch our public key from DB, so it must match the local keypair.
      // Best-effort: requires the "own profile update" RLS policy; skip if absent.
      final profilePublicKey = profile['public_key'] as String?;
      if (profilePublicKey != publicKey) {
        try {
          await _ensureProfile(
            userId: authResponse.user!.id,
            username: username,
            publicKey: publicKey,
          );
        } catch (_) {
          // RLS policy missing or network error — login still succeeds.
          // Apply the updated rls.sql to Supabase to enable key syncing.
        }
      }
    }

    await _persistSession(authResponse.user!.id, username, publicKey);

    return AuthResult(
      userId: authResponse.user!.id,
      username: username,
      publicKey: publicKey,
      token: token,
    );
  }

  // ─── Session ──────────────────────────────────────────────────────────────────

  /// Best-effort session refresh.
  ///
  /// Supabase access tokens are short-lived (~1 hour by default). Without a
  /// periodic refresh the app silently dies after the first hour. We call this
  /// on app start and again whenever the app returns to the foreground.
  ///
  /// Behaviour:
  ///   - No current session         → no-op (returns false; user is signed out)
  ///   - Refresh succeeds           → returns true, secure storage updated
  ///   - Network/transient failure  → swallowed (returns false), keep cached session
  ///   - Token genuinely revoked    → rethrows AuthException so the BLoC can sign out
  Future<bool> refreshSessionIfPossible() async {
    final session = _supabase.auth.currentSession;
    if (session == null) return false;

    // Don't burn quota on every foreground if we're nowhere near expiry.
    final expiresAt = session.expiresAt;
    if (expiresAt != null) {
      final remaining = expiresAt - DateTime.now().millisecondsSinceEpoch ~/ 1000;
      // Refresh when within 10 minutes of expiry.
      if (remaining > 600) return true;
    }

    try {
      final response = await _supabase.auth.refreshSession();
      developer.log('Session refreshed', name: 'AuthRepository');
      return response.session != null;
    } on AuthException {
      // Token rejected by server (revoked, password changed, etc.) — propagate.
      rethrow;
    } catch (e) {
      // Network blip / DNS / Supabase down → keep the cached token; the next
      // foreground or API call will retry.
      developer.log(
        'Session refresh transient failure (keeping cache)',
        name: 'AuthRepository', error: e,
      );
      return false;
    }
  }

  Future<AuthResult?> getStoredSession() async {
    final session = _supabase.auth.currentSession;
    final user = _supabase.auth.currentUser;

    if (session == null || user == null) {
      return null;
    }

    final userId = await _secureStorage.read(AppConstants.userIdStorageKey);
    final username = await _secureStorage.read(AppConstants.usernameStorageKey);
    final pubKey = await _secureStorage.read(AppConstants.publicKeyStorageKey);

    if (userId == null || username == null || pubKey == null) {
      return null;
    }

    return AuthResult(
      userId: userId,
      username: username,
      publicKey: pubKey,
      token: session.accessToken,
    );
  }

  // ─── Google Sign-In ───────────────────────────────────────────────────────────

  Future<AuthResult?> googleSignIn() async {
    final googleUser = await GoogleSignIn(
      serverClientId: _googleWebClientId.isEmpty ? null : _googleWebClientId,
    ).signIn();

    if (googleUser == null) return null; // user cancelled

    final googleAuth = await googleUser.authentication;
    final idToken = googleAuth.idToken;
    if (idToken == null) throw Exception('Google sign-in failed: no ID token.');

    final authResponse = await _supabase.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      accessToken: googleAuth.accessToken,
    );

    if (authResponse.user == null) throw Exception('Google sign-in failed.');

    final publicKey = await _keyManager.getOrGeneratePublicKey();

    final profile = await _supabase
        .from('profiles')
        .select()
        .eq('id', authResponse.user!.id)
        .maybeSingle();

    var username = googleUser.displayName?.replaceAll(' ', '').toLowerCase()
        ?? googleUser.email.split('@').first;

    if (profile == null) {
      await _ensureProfile(
        userId: authResponse.user!.id,
        username: username,
        publicKey: publicKey,
      );
    } else {
      final profileUsername = profile['username'] as String?;
      if (profileUsername != null && profileUsername.trim().isNotEmpty) {
        username = profileUsername;
      }
    }

    await _persistSession(authResponse.user!.id, username, publicKey);

    return AuthResult(
      userId: authResponse.user!.id,
      username: username,
      publicKey: publicKey,
      token: authResponse.session!.accessToken,
    );
  }

  // ─── Forgot Password ──────────────────────────────────────────────────────────

  Future<void> forgotPassword(String email) async {
    final normalizedEmail = _normalizeEmail(email);
    await _supabase.auth.resetPasswordForEmail(
      normalizedEmail,
      redirectTo: _normalizeEmailRedirectTo(),
    );
  }

  // ─── Change Username ──────────────────────────────────────────────────────────

  Future<void> changeUsername(String newUsername) async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('Not authenticated.');
    await _supabase.from('profiles').update({'username': newUsername}).eq('id', user.id);
    await _secureStorage.write(AppConstants.usernameStorageKey, newUsername);
  }

  // ─── Change Password (email-based reset) ─────────────────────────────────────

  /// Sends a password reset email to the currently signed-in user's address.
  /// The user must click the link in that email to set a new password.
  Future<String> sendPasswordResetToCurrentUser() async {
    final email = _supabase.auth.currentUser?.email;
    if (email == null || email.isEmpty) {
      throw Exception('No email address found for this account.');
    }
    await _supabase.auth.resetPasswordForEmail(
      email,
      redirectTo: _normalizeEmailRedirectTo(),
    );
    return email;
  }

  Future<void> logout() async {
    await _supabase.auth.signOut();
    await _secureStorage.delete(AppConstants.jwtStorageKey);
    await _secureStorage.delete(AppConstants.userIdStorageKey);
    await _secureStorage.delete(AppConstants.usernameStorageKey);
    // Keep keypair — it IS the identity. Wiping publicKeyStorageKey here
    // forces getOrGeneratePublicKey() to regenerate on next login, which
    // overwrites the private key and silently breaks every existing friend
    // pairing (their stored friendPublicKey no longer matches our new key).
  }

  Future<void> _persistSession(String userId, String username, String publicKey) async {
    await _secureStorage.write(AppConstants.userIdStorageKey, userId);
    await _secureStorage.write(AppConstants.usernameStorageKey, username);
    await _secureStorage.write(AppConstants.publicKeyStorageKey, publicKey);
  }

  String _usernameToEmail(String username) {
    final normalized = username.trim().toLowerCase();
    return '$normalized@veil.app';
  }

  String _normalizeEmail(String email) {
    final normalized = email.trim().toLowerCase();
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(normalized)) {
      throw Exception('Please enter a valid email address.');
    }
    return normalized;
  }

  String _identifierToEmail(String identifier) {
    final normalized = identifier.trim().toLowerCase();
    if (normalized.contains('@')) return normalized;
    return _usernameToEmail(normalized);
  }

  String _emailToUsername(String email) {
    final at = email.indexOf('@');
    if (at <= 0) return email;
    return email.substring(0, at);
  }

  String? _normalizeEmailRedirectTo() {
    final value = _emailRedirectTo.trim();
    if (value.isEmpty) return null;

    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasScheme) return null;

    return value;
  }

  Future<void> _ensureProfile({
    required String userId,
    required String username,
    required String publicKey,
  }) async {
    await _supabase.from('profiles').upsert({
      'id': userId,
      'username': username,
      'public_key': publicKey,
    });
  }
}

// ─── Result Model ─────────────────────────────────────────────────────────────

class AuthResult {
  final String userId;
  final String username;
  final String publicKey;
  final String token;

  const AuthResult({
    required this.userId,
    required this.username,
    required this.publicKey,
    required this.token,
  });

  factory AuthResult.fromJson(Map<String, dynamic> json, String token) => AuthResult(
    userId:    json['id']         as String,
    username:  json['username']   as String,
    publicKey: json['public_key'] as String,
    token:     token,
  );
}
