// Veil main.dart entry point


import 'dart:developer' as developer;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'core/di/service_locator.dart';
import 'core/crypto/key_manager.dart';
import 'core/storage/secure_storage.dart';
import 'core/storage/local_db.dart';
import 'features/auth/repository/auth_repository.dart';
import 'features/friends/repository/friends_repository.dart';
import 'features/here/repository/here_repository.dart';
import 'features/pairing/services/key_exchange_service.dart';

import 'app/veil_app.dart';

/// Top-level handler required by firebase_messaging for background/killed state.
/// Must be a top-level function (not a class method) and annotated so the Dart
/// AOT compiler keeps it when tree-shaking.
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Firebase must be re-initialised in the background isolate.
  await Firebase.initializeApp();
  // The notification is already displayed by the system (it's a notification
  // message). Nothing else to do here — taps are handled by onMessageOpenedApp.
}

String _supabaseUrl = const String.fromEnvironment('SUPABASE_URL');
String _supabaseAnonKey = const String.fromEnvironment('SUPABASE_ANON_KEY');



final GlobalKey<ScaffoldMessengerState> globalScaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // FlutterCryptography auto-enables OS Native APIs for AES-GCM in modern
  // versions of cryptography_flutter — no explicit enable() call needed.

  // Screen security is disabled because flutter_windowmanager is deprecated.
  // Using an alternative platform channel approach or plugin would recreate this functionality

  // Register the background handler before anything else — firebase_messaging
  // requires this to be set before runApp so the platform channel is wired up
  // in time for background/killed-state delivery.
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  try {
    await _bootCore();
    runApp(const VeilApp());
  } catch (error) {
    runApp(_BootErrorApp(message: error.toString()));
  }
}

Future<void> _bootCore() async {
  try {
    await dotenv.load(fileName: ".env");
    if (_supabaseUrl.isEmpty) _supabaseUrl = dotenv.env['SUPABASE_URL'] ?? '';
    if (_supabaseAnonKey.isEmpty) _supabaseAnonKey = dotenv.env['SUPABASE_ANON_KEY'] ?? '';
  } catch (e) {
    // .env not found, using --dart-define fallbacks safely
  }

  _validateRuntimeConfig();

  await Firebase.initializeApp();

  if (!kIsWeb) {
    try {
      FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
    } catch (e) {
      developer.log('Crashlytics not configured: $e', name: 'main');
    }
  }

  await Supabase.initialize(
    url: _supabaseUrl,
    anonKey: _supabaseAnonKey,
    authOptions: const FlutterAuthClientOptions(
      authFlowType: AuthFlowType.pkce,
    ),
  );

  final supabase = Supabase.instance.client;
  serviceLocator.registerSingleton<SupabaseClient>(supabase);

  final secureStorage = VeilSecureStorage();
  serviceLocator.registerSingleton<VeilSecureStorage>(secureStorage);

  final keyManager = KeyManager(secureStorage);
  serviceLocator.registerSingleton<KeyManager>(keyManager);

  final authRepo = AuthRepository(
    supabase:      supabase,
    keyManager:    keyManager,
    secureStorage: secureStorage,
  );
  serviceLocator.registerSingleton<AuthRepository>(authRepo);
  
  final friendsRepo = FriendsRepository(
    supabase: supabase,
  );
  serviceLocator.registerSingleton<FriendsRepository>(friendsRepo);
  
  final hereRepo = HereRepository(
    supabase: supabase,
  );
  serviceLocator.registerSingleton<HereRepository>(hereRepo);

  final keyExchangeService = KeyExchangeService();

  serviceLocator.registerSingleton<KeyExchangeService>(keyExchangeService);

  serviceLocator.registerSingleton<VeilLocalDatabase>(VeilLocalDatabase());
}

void _validateRuntimeConfig() {
  final missing = <String>[];

  if (_supabaseUrl.isEmpty) missing.add('SUPABASE_URL');
  if (_supabaseAnonKey.isEmpty) missing.add('SUPABASE_ANON_KEY');

  if (missing.isNotEmpty) {
    throw StateError(
      'Missing required --dart-define values: ${missing.join(', ')}',
    );
  }

  final parsedUrl = Uri.tryParse(_supabaseUrl);
  final hasValidHost =
      parsedUrl != null && parsedUrl.hasScheme && parsedUrl.hasAuthority;
  if (!hasValidHost) {
    throw StateError(
      'SUPABASE_URL must be a full URL, for example: https://<project-ref>.supabase.co',
    );
  }
}

class _BootErrorApp extends StatelessWidget {
  final String message;

  const _BootErrorApp({required this.message});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFF050506),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Veil setup required',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Provide SUPABASE_URL and SUPABASE_ANON_KEY using --dart-define or add them to your .env file.',
                  style: TextStyle(
                    color: Color(0xFFB0B6C3),
                    fontSize: 16,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                SelectableText(
                  message,
                  style: const TextStyle(
                    color: Color(0xFFFF7777),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
