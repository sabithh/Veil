// Veil Auth Repository
// Handles registration, login, and session management.

import 'dart:async';
import 'dart:developer' as developer;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/crypto/key_manager.dart';
import '../../../core/storage/secure_storage.dart';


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

  Future<AuthResult> register(
      String username, String email, String password) async {
    // Generate keypair FIRST — private key never leaves device
    final publicKey = await _keyManager.generateAndStoreKeypair();

    final normalizedEmail = _normalizeEmail(email);

    // Store username before signUp so getStoredSession() can create the profile
    // with the correct username after the user taps the confirmation link.
    await _secureStorage.write(AppConstants.usernameStorageKey, username);

    // If the account already exists and credentials are correct, sign in
    // directly to avoid sending another confirmation email.
    // IMPORTANT: only upsert the profile if the stored username matches what
    // the user typed — never silently rename an existing account.
    try {
      final existingAuth = await _supabase.auth.signInWithPassword(
        email: normalizedEmail,
        password: password,
      );

      final existingUser = existingAuth.user;
      final existingSession = existingAuth.session;
      if (existingUser != null && existingSession != null) {
        // Read the existing profile username before overwriting.
        final existingProfile = await _supabase
            .from('profiles')
            .select('username')
            .eq('id', existingUser.id)
            .maybeSingle();
        final existingUsername = existingProfile?['username'] as String?;
        // Only update the profile username if no username is set yet,
        // preserving the account owner's chosen name on re-registration.
        final effectiveUsername =
            (existingUsername != null && existingUsername.trim().isNotEmpty)
                ? existingUsername
                : username;
        await _ensureProfile(
          userId: existingUser.id,
          username: effectiveUsername,
          publicKey: publicKey,
        );
        await _persistSession(existingUser.id, effectiveUsername, publicKey);
        return AuthResult(
          userId: existingUser.id,
          username: effectiveUsername,
          publicKey: publicKey,
          token: existingSession.accessToken,
        );
      }
    } on AuthException catch (e) {
      final message = e.message.toLowerCase();
      final code = e.code ?? '';
      final canAttemptSignUp = message.contains('invalid login credentials') ||
          message.contains('user not found') ||
          code == 'invalid_credentials' ||
          code == 'user_not_found';
      if (!canAttemptSignUp) rethrow;
    }

    final authResponse = await _supabase.auth.signUp(
      email: normalizedEmail,
      password: password,
      // No emailRedirectTo → Supabase sends a 6-digit OTP code.
    );

    final signedUpUser = authResponse.user;
    if (signedUpUser == null) throw Exception('Registration failed.');

    // Email confirmation disabled in Supabase — session is immediate.
    if (authResponse.session != null) {
      await _ensureProfile(
          userId: signedUpUser.id, username: username, publicKey: publicKey);
      await _persistSession(signedUpUser.id, username, publicKey);
      return AuthResult(
        userId: signedUpUser.id,
        username: username,
        publicKey: publicKey,
        token: authResponse.session!.accessToken,
      );
    }

    // Email confirmation required → OTP was sent; show the OTP screen.
    throw AuthOtpPendingSignal(email: normalizedEmail);
  }

  // ─── Login ────────────────────────────────────────────────────────────────────

  Future<AuthResult> login(String identifier, String password) async {
    final email = await _identifierToEmail(identifier);

    final authResponse = await _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );

    final signedInUser = authResponse.user;
    final signedInSession = authResponse.session;
    if (signedInUser == null || signedInSession == null) {
      throw Exception('Login failed.');
    }

    // Fetch profile (or backfill it for legacy/incomplete sign-ups).
    final profile = await _supabase
        .from('profiles')
        .select()
        .eq('id', signedInUser.id)
        .maybeSingle();

    final token = signedInSession.accessToken;
    var username = _emailToUsername(email);
    // Local keypair is authoritative — private key never leaves the device.
    // Always derive publicKey from the local keypair so signing and the DB stay in sync.
    final publicKey = await _keyManager.getOrGeneratePublicKey();

    if (profile == null) {
      await _ensureProfile(
        userId: signedInUser.id,
        username: username,
        publicKey: publicKey,
      );
    } else {
      final profileUsername = profile['username'] as String?;
      if (profileUsername != null && profileUsername.trim().isNotEmpty) {
        username = profileUsername;
      }
      // Sync local keys to DB if they diverge (e.g. reinstall, new device).
      // Friends fetch our public key from DB, so it must match the local keypair.
      // Best-effort: requires the "own profile update" RLS policy; skip if absent.
      final profilePublicKey = profile['public_key'] as String?;
      final profileX25519Key = profile['x25519_public_key'] as String?;
      final localX25519Key = await _keyManager.getOrGenerateX25519PublicKey();
      if (profilePublicKey != publicKey || profileX25519Key != localX25519Key) {
        try {
          await _ensureProfile(
            userId: signedInUser.id,
            username: username,
            publicKey: publicKey,
          );
        } catch (e, st) {
          // RLS policy missing or network error — login still succeeds.
          // Log prominently: a key mismatch means friends will fail to decrypt
          // our messages until the next login that successfully syncs.
          developer.log(
            'WARNING: Public key sync failed during login. Friends may fail '
            'to decrypt your messages until keys are re-synced. '
            'Apply the latest rls.sql to Supabase to enable key syncing.',
            name: 'AuthRepository',
            error: e,
            stackTrace: st,
          );
        }
      }
    }

    await _persistSession(signedInUser.id, username, publicKey);

    // Clean up any FCM token deletion that failed during a previous offline logout.
    unawaited(cleanupPendingFcmDelete());

    return AuthResult(
      userId: signedInUser.id,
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
      final remaining =
          expiresAt - DateTime.now().millisecondsSinceEpoch ~/ 1000;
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
        name: 'AuthRepository',
        error: e,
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

    final storedUserId =
        await _secureStorage.read(AppConstants.userIdStorageKey);
    final storedUsername =
        await _secureStorage.read(AppConstants.usernameStorageKey);
    final storedPubKey =
        await _secureStorage.read(AppConstants.publicKeyStorageKey);
    String? username = storedUsername;
    String? pubKey = storedPubKey;

    // Rebuild missing cache fields from authoritative sources so a partially
    // cleared secure storage does not force an unnecessary sign-out.
    if (username == null || username.isEmpty) {
      try {
        final profile = await _supabase
            .from('profiles')
            .select('username')
            .eq('id', user.id)
            .maybeSingle();
        final profileUsername = profile?['username'] as String?;
        if (profileUsername != null && profileUsername.trim().isNotEmpty) {
          username = profileUsername;
        }
      } catch (e, st) {
        developer.log(
          'Failed to recover username from profile',
          name: 'AuthRepository',
          error: e,
          stackTrace: st,
        );
      }
      username ??= _emailToUsername(user.email ?? user.id);
    }

    pubKey ??= await _keyManager.getOrGeneratePublicKey();

    final needsCacheRepair = storedUserId != user.id ||
        storedUsername == null ||
        storedPubKey == null;
    if (needsCacheRepair || username.isEmpty) {
      await _persistSession(user.id, username, pubKey);
    }

    // Best-effort: keep x25519_public_key in Supabase current on every startup.
    // Users who have a stored session never go through login(), so without this
    // call their x25519 key may be absent from the DB, causing key-derivation
    // asymmetry with friends who do go through login() (silent decrypt failures).
    // Any failure is logged at WARNING level — key sync failures are not fatal
    // but they will cause E2E decryption issues for friends until resolved.
    unawaited(_ensureProfile(
      userId: user.id,
      username: username,
      publicKey: pubKey,
    ).catchError((Object e, StackTrace st) {
      developer.log(
        'WARNING: Startup key sync failed — friends may fail to decrypt messages '
        'until this device successfully connects and re-syncs keys.',
        name: 'AuthRepository',
        error: e,
        stackTrace: st,
      );
    }));

    return AuthResult(
      userId: user.id,
      username: username,
      publicKey: pubKey,
      token: session.accessToken,
    );
  }

  // ─── Google Sign-In ───────────────────────────────────────────────────────────

  /// Opens the system browser for Google OAuth via Supabase.
  /// Returns null immediately — the session is delivered asynchronously via
  /// the deep link handler in VeilApp, which fires AuthCheckRequested.
  Future<AuthResult?> googleSignIn() async {
    await _supabase.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: 'veil://login-callback',
    );
    return null;
  }

  // ─── Forgot Password (OTP) ────────────────────────────────────────────────────

  /// Sends a 6-digit OTP for password recovery.
  /// [identifier] may be an email address or a username — both are resolved.
  Future<void> forgotPassword(String identifier) async {
    final email = await _identifierToEmail(identifier.trim());
    await _supabase.auth.resetPasswordForEmail(email);
  }

  // ─── Verify OTP ──────────────────────────────────────────────────────────────

  /// Verifies a 6-digit OTP.
  ///
  /// [otpType] must be `'signup'` or `'recovery'`.
  /// - For signup: the session is established and [AuthResult] is returned.
  /// - For recovery: the session is established so [updatePasswordAfterReset]
  ///   can be called immediately after; returns null.
  Future<AuthResult?> verifyOtp({
    required String email,
    required String token,
    required String otpType,
  }) async {
    final type = otpType == 'signup' ? OtpType.signup : OtpType.recovery;

    final response = await _supabase.auth.verifyOTP(
      email: email,
      token: token,
      type: type,
    );

    if (response.user == null) {
      throw Exception('OTP verification failed.');
    }

    if (otpType == 'recovery') {
      // Session is now live; caller should prompt for a new password.
      return null;
    }

    // ── signup path ──
    final publicKey = await _keyManager.getOrGeneratePublicKey();

    final profile = await _supabase
        .from('profiles')
        .select()
        .eq('id', response.user!.id)
        .maybeSingle();

    // Prefer the username stored during register() → OTP screen → verify flow.
    // Fall back to profile DB value, then email-derived name as last resort.
    final storedUsername = await _secureStorage.read(AppConstants.usernameStorageKey);
    var username = (storedUsername != null && storedUsername.trim().isNotEmpty)
        ? storedUsername
        : _emailToUsername(email);
    if (profile != null) {
      final profileUsername = profile['username'] as String?;
      if (profileUsername != null && profileUsername.trim().isNotEmpty) {
        username = profileUsername;
      }
    } else {
      await _ensureProfile(
        userId: response.user!.id,
        username: username,
        publicKey: publicKey,
      );
    }

    await _persistSession(response.user!.id, username, publicKey);

    final accessToken = response.session?.accessToken ??
        _supabase.auth.currentSession?.accessToken;
    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('OTP verified but no active session was created.');
    }

    return AuthResult(
      userId: response.user!.id,
      username: username,
      publicKey: publicKey,
      token: accessToken,
    );
  }

  // ─── Update Password After Reset ─────────────────────────────────────────────

  /// Updates the signed-in user's password after a successful recovery OTP.
  /// Must be called when a valid session is already active (i.e. after [verifyOtp]
  /// with type `'recovery'`).
  Future<AuthResult> updatePasswordAfterReset(String newPassword) async {
    final response = await _supabase.auth.updateUser(
      UserAttributes(password: newPassword),
    );

    if (response.user == null) {
      throw Exception('Password update failed.');
    }

    final publicKey = await _keyManager.getOrGeneratePublicKey();

    final profile = await _supabase
        .from('profiles')
        .select()
        .eq('id', response.user!.id)
        .maybeSingle();

    var username = _emailToUsername(response.user!.email ?? '');
    if (profile != null) {
      final profileUsername = profile['username'] as String?;
      if (profileUsername != null && profileUsername.trim().isNotEmpty) {
        username = profileUsername;
      }
    }

    final session = _supabase.auth.currentSession;
    if (session == null) {
      throw Exception('No active session after password update.');
    }

    await _persistSession(response.user!.id, username, publicKey);

    return AuthResult(
      userId: response.user!.id,
      username: username,
      publicKey: publicKey,
      token: session.accessToken,
    );
  }

  // ─── Change Password (email-based reset) ─────────────────────────────────────

  /// Gets the currently signed-in user's email address.
  String? getCurrentUserEmail() {
    return _supabase.auth.currentUser?.email;
  }

  Future<void> logout() async {
    // Remove FCM token so notifications are no longer routed to this device
    // after the user signs out. If offline, flag it for cleanup on next login.
    try {
      final uid = _supabase.auth.currentUser?.id;
      if (uid != null) {
        await _supabase.from('fcm_tokens').delete().eq('user_id', uid);
        // Clear any pending retry flag since we just succeeded.
        await _secureStorage.delete(AppConstants.pendingFcmDeleteKey);
      }
    } catch (e) {
      // Offline or network error — mark for cleanup on next successful login
      // so the device token doesn't keep receiving notifications after logout.
      developer.log(
        'FCM token delete failed (offline?) — flagged for retry on next login',
        name: 'AuthRepository',
        error: e,
      );
      try {
        final uid = _supabase.auth.currentUser?.id;
        if (uid != null) {
          await _secureStorage.write(AppConstants.pendingFcmDeleteKey, uid);
        }
      } catch (_) {}
    }
    await _supabase.auth.signOut();
    await _secureStorage.delete(AppConstants.jwtStorageKey);
    await _secureStorage.delete(AppConstants.userIdStorageKey);
    await _secureStorage.delete(AppConstants.usernameStorageKey);
    // Keep keypair — it IS the identity. Wiping publicKeyStorageKey here
    // forces getOrGeneratePublicKey() to regenerate on next login, which
    // overwrites the private key and silently breaks every existing friend
    // pairing (their stored friendPublicKey no longer matches our new key).
  }

  /// Called at the start of a new authenticated session to clean up any
  /// FCM token deletion that failed during a previous offline logout.
  Future<void> cleanupPendingFcmDelete() async {
    try {
      final pendingUid = await _secureStorage.read(AppConstants.pendingFcmDeleteKey);
      if (pendingUid == null) return;
      // Safety: only delete tokens belonging to the currently signed-in user.
      // On a shared device a different person may have signed in since the
      // failed logout, and we must not delete their FCM registration.
      final currentUid = _supabase.auth.currentUser?.id;
      if (currentUid == null || currentUid != pendingUid) {
        // Clear the pending flag regardless — it no longer applies.
        await _secureStorage.delete(AppConstants.pendingFcmDeleteKey);
        return;
      }
      await _supabase.from('fcm_tokens').delete().eq('user_id', pendingUid);
      await _secureStorage.delete(AppConstants.pendingFcmDeleteKey);
      developer.log('Cleaned up pending FCM token deletion for $pendingUid', name: 'AuthRepository');
    } catch (e) {
      // Still offline — will retry on next login.
      developer.log('Pending FCM token cleanup failed, will retry later', name: 'AuthRepository', error: e);
    }
  }

  /// Permanently deletes the account and all associated local data.
  ///
  /// Requires the `delete_my_account` PostgreSQL function to be deployed on
  /// Supabase (SECURITY DEFINER, deletes the row from auth.users for the
  /// calling user). Profile data is deleted via RLS before signing out.
  Future<void> deleteAccount() async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('Not authenticated.');

    // Remove profile row first (covered by RLS: own row only).
    await _supabase.from('profiles').delete().eq('id', user.id);

    // Delete the auth user via a server-side SECURITY DEFINER RPC.
    // SQL: create or replace function delete_my_account()
    //      returns void language plpgsql security definer as $$
    //      begin delete from auth.users where id = auth.uid(); end $$;
    await _supabase.rpc('delete_my_account');

    // Wipe all local state, including the keypair, since the identity is gone.
    await _supabase.auth.signOut();
    await _secureStorage.deleteAll();
  }

  Future<void> _persistSession(
      String userId, String username, String publicKey) async {
    await _secureStorage.write(AppConstants.userIdStorageKey, userId);
    await _secureStorage.write(AppConstants.usernameStorageKey, username);
    await _secureStorage.write(AppConstants.publicKeyStorageKey, publicKey);
  }

  String _normalizeEmail(String email) {
    final normalized = email.trim().toLowerCase();
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(normalized)) {
      throw Exception('Please enter a valid email address.');
    }
    return normalized;
  }

  Future<String> _identifierToEmail(String identifier) async {
    final normalized = identifier.trim().toLowerCase();
    if (normalized.contains('@')) return normalized;

    // Look up the real email for this username via a server-side RPC so we can
    // pass the correct email to signInWithPassword (Supabase auth uses email).
    try {
      final result = await _supabase.rpc(
        'get_email_by_username',
        params: {'p_username': normalized},
      );
      if (result is String && result.contains('@')) return result;
    } catch (e, st) {
      developer.log(
        'Username email lookup failed',
        name: 'AuthRepository',
        error: e,
        stackTrace: st,
      );
    }

    // Use a generic error to avoid confirming whether a username exists
    // (username enumeration defence).
    throw Exception('Incorrect username or password.');
  }

  String _emailToUsername(String email) {
    final at = email.indexOf('@');
    if (at <= 0) return email;
    return email.substring(0, at);
  }


  Future<void> _ensureProfile({
    required String userId,
    required String username,
    required String publicKey,
  }) async {
    final x25519PublicKey = await _keyManager.getOrGenerateX25519PublicKey();
    await _supabase.from('profiles').upsert({
      'id': userId,
      'username': username,
      'public_key': publicKey,
      'x25519_public_key': x25519PublicKey,
    });
  }

  Future<AuthResult> updateUsername(String newUsername) async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');
    final pubKey = await _keyManager.getPublicKey();
    await _supabase.from('profiles').update({'username': newUsername}).eq('id', user.id);
    await _persistSession(user.id, newUsername, pubKey);
    final session = _supabase.auth.currentSession;
    return AuthResult(
      userId: user.id,
      username: newUsername,
      publicKey: pubKey,
      token: session?.accessToken ?? '',
    );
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

  factory AuthResult.fromJson(Map<String, dynamic> json, String token) =>
      AuthResult(
        userId: json['id'] as String,
        username: json['username'] as String,
        publicKey: json['public_key'] as String,
        token: token,
      );
}

// ─── Internal Signals ─────────────────────────────────────────────────────────

/// Thrown by [AuthRepository.register] when Supabase requires OTP confirmation
/// before issuing a session. The BLoC catches this and emits [AuthOtpPending].
class AuthOtpPendingSignal implements Exception {
  final String email;
  const AuthOtpPendingSignal({required this.email});
}
/ /   C o d e R a b b i t   A u d i t   T r i g g e r  
 