import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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
  final _secureStorage = serviceLocator<VeilSecureStorage>();
  final _supabase = serviceLocator<SupabaseClient>();
  
  QrPayload? _payload;
  bool _isLoading = true;
  RealtimeChannel? _channel;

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

      final x25519PublicKey = await _secureStorage.read(AppConstants.x25519PublicKeyKey);
      if (x25519PublicKey == null) throw Exception('Static X25519 public key missing');

      if (!mounted) return;
      setState(() {
        _payload = QrPayload(
          userId: user.id,
          username: username,
          signingPublicKey: signingPublicKey,
          ephemeralPublicKey: x25519PublicKey,
          timestamp: DateTime.now().millisecondsSinceEpoch,
        );
        _isLoading = false;
      });

      // Listen for the online pairing response from User B
      _channel = _supabase.channel('qr_pairing_${user.id}');
      _channel!.onBroadcast(
        event: 'pairing_response',
        callback: (payload) {
          if (!mounted) return;
          final qrDataBase64 = payload['qrData'] as String?;
          if (qrDataBase64 != null) {
            // Unsubscribe immediately so we don't process it twice
            _supabase.removeChannel(_channel!);
            _channel = null;
            
            final friendPayload = QrPayload.fromBase64(qrDataBase64);
            // Simulate that User A just scanned User B's QR code, so they both go to SAS verify!
            // Wait, we need to pass it back to router.
            // But QrShowScreen doesn't have an onQrScan callback! 
            // We can just pop and pass it back.
            Navigator.pop(context, friendPayload);
          }
        },
      ).subscribe();

    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to generate code: $e')),
      );
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    if (_channel != null) {
      _supabase.removeChannel(_channel!);
    }
    super.dispose();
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
            // ── Emulator bypass: Copy payload to clipboard ──
            FilledButton.tonalIcon(
              icon: const Icon(Icons.copy_rounded),
              label: const Text('Emulator bypass: Copy QR text'),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: qrData));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('QR code copied to clipboard')),
                );
              },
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
