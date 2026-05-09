// Veil main.dart entry point

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/di/service_locator.dart';
import 'core/crypto/key_manager.dart';
import 'core/storage/secure_storage.dart';
import 'features/auth/repository/auth_repository.dart';
import 'features/friends/repository/friends_repository.dart';
import 'features/pairing/services/key_exchange_service.dart';
import 'app/veil_app.dart';

const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

final GlobalKey<ScaffoldMessengerState> globalScaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await _bootCore();
    runApp(const VeilApp());
  } catch (error) {
    runApp(_BootErrorApp(message: error.toString()));
  }
}

Future<void> _bootCore() async {
  _validateRuntimeConfig();

  await Firebase.initializeApp();

  await Supabase.initialize(
    url: _supabaseUrl,
    anonKey: _supabaseAnonKey,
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
  
  final keyExchangeService = KeyExchangeService(
    keyManager: keyManager,
  );
  serviceLocator.registerSingleton<KeyExchangeService>(keyExchangeService);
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
                  'Provide SUPABASE_URL and SUPABASE_ANON_KEY using --dart-define.',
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
