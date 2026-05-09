import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/crypto/key_manager.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/di/service_locator.dart';
import '../models/qr_payload.dart';

class QrShowScreen extends StatefulWidget {
  const QrShowScreen({super.key});

  @override
  State<QrShowScreen> createState() => _QrShowScreenState();
}

class _QrShowScreenState extends State<QrShowScreen> {
  final _keyManager = serviceLocator<KeyManager>();
  final _secureStorage = serviceLocator<VeilSecureStorage>();
  final _supabase = serviceLocator<SupabaseClient>();
  
  QrPayload? _payload;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _generatePayload();
  }

  Future<void> _generatePayload() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) throw Exception('Not signed in');

      final username = await _secureStorage.read(AppConstants.usernameStorageKey);
      final signingPublicKey = await _secureStorage.read(AppConstants.publicKeyStorageKey);

      if (username == null || signingPublicKey == null) {
        throw Exception('Key material missing — try signing out and back in');
      }

      // Generate ephemeral key for ECDH derivation
      final ephemeralKp = await _keyManager.generateX25519KeyPair();

      if (!mounted) return;
      setState(() {
        _payload = QrPayload(
          userId: user.id,
          username: username,
          signingPublicKey: signingPublicKey,
          ephemeralPublicKey: ephemeralKp.publicKeyBase64,
          timestamp: DateTime.now().millisecondsSinceEpoch,
        );
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to generate code: $e')),
      );
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: Colors.purpleAccent)),
      );
    }

    if (_payload == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Show QR Code')),
        body: const Center(child: Text('Failed to load payload')),
      );
    }

    final qrData = _payload!.toBase64();

    return Scaffold(
      appBar: AppBar(title: const Text('Your Veil QR Code')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Show this to a friend to pair',
              style: TextStyle(fontSize: 18, color: Colors.white70),
            ),
            const SizedBox(height: 30),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: QrImageView(
                data: qrData,
                version: QrVersions.auto,
                size: 250.0,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 30),
            const Text(
              'This QR code is valid temporarily.',
              style: TextStyle(color: Colors.white54),
            ),
          ],
        ),
      ),
    );
  }
}
