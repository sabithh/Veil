// Veil Simulated Radio
// Simulates a long-range radio using BLE/WiFi Direct for testing.
// Provides full functionality including scanning, beaconing, and messaging.

import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:math';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../protocol/packet.dart';
import 'radio_manager.dart';

class SimulatedVeilRadio implements VeilRadioInterface {
  static const _uuid = Uuid();
  final _random = Random();

  // BLE service UUID for Veil
  static const String _veilServiceUuid = '0000FFF0-0000-1000-8000-00805F9B34FB';

  double _activeFrequency;
  double _signalStrengthDbm = -80.0;
  bool   _isConnected       = false;

  final _packetController = StreamController<RadioPacket>.broadcast();
  final _noiseSimulator   = _NoiseSimulator();
  
  Timer? _scanTimer;
  Timer? _noiseUpdateTimer;
  StreamSubscription<List<ScanResult>>? _bleScanSub;

  RealtimeChannel? _simulatedRadioChannel;

  SimulatedVeilRadio({required List<double> candidateFrequencies})
      : _activeFrequency = candidateFrequencies.isNotEmpty
            ? candidateFrequencies.first
            : 476.0;

  // ─── Interface Implementation ───────────────────────────────────────────────

  @override
  Future<void> initialize() async {
    // Connect to Supabase Broadcast as our local sim substitute.
    // This is development-only scaffolding for two emulators to exchange
    // simulated "radio" packets. In production, a real SDR takes over and
    // no internet is required. Failures here are non-fatal — the radio must
    // still come up so the user can continue using the app offline.
    try {
      _simulatedRadioChannel =
          Supabase.instance.client.channel('public:simulated_radio_mesh');
      _simulatedRadioChannel?.onBroadcast(
          event: 'packet_burst',
          callback: (Map<String, dynamic> payload) {
            try {
              // In supabase_flutter v2, the callback receives the wrapped payload:
              // {event, payload: {packet: ...}, type}. In some versions the user
              // payload is delivered flat. Handle both structures defensively.
              final inner = payload['payload'] is Map<String, dynamic>
                  ? payload['payload'] as Map<String, dynamic>
                  : payload;
              final packetMap = inner['packet'] as Map<String, dynamic>?;
              if (packetMap != null) {
                final packet = RadioPacket.fromJson(packetMap);
                _packetController.add(packet);
              }
            } catch (e, st) {
              developer.log(
                'Failed to decode broadcast packet',
                name: 'SimulatedVeilRadio',
                error: e,
                stackTrace: st,
              );
            }
          }).subscribe();
    } catch (_) {
      // Offline — the simulation link is down. The radio still initializes;
      // in production RF mode this branch is never hit.
      _simulatedRadioChannel = null;
    }

    // Request BLE permissions
    try {
      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 1));
      await FlutterBluePlus.stopScan();
    } catch (_) {
      // BLE not available — fall back to pure simulation
    }

    // Start noise simulation
    _noiseUpdateTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _noiseSimulator.tick();
      _updateSignalStrength();
    });
  }

  @override
  Future<void> startScanning() async {
    // Try BLE scan
    try {
      _bleScanSub = FlutterBluePlus.scanResults.listen((results) {
        for (final r in results) {
          if (r.advertisementData.serviceUuids
              .any((u) => u.toString().toUpperCase().contains('FFF0'))) {
            // Another Veil device detected — decode advertisement payload
            _handleBleAdvertisement(r);
          }
        }
      });

      await FlutterBluePlus.startScan(
        withServices: [Guid(_veilServiceUuid)],
        continuousUpdates: true,
      );
    } catch (_) {
      // BLE unavailable — pure simulation
    }

    // Simulate receiving packets from the "network"
    _scanTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (_random.nextDouble() > 0.5) {
        _simulateIncomingPacket();
      }
    });
  }

  @override
  Future<void> stopScanning() async {
    _scanTimer?.cancel();
    _bleScanSub?.cancel();
    _bleScanSub = null;
    try {
      await FlutterBluePlus.stopScan();
    } catch (_) {}
  }

  @override
  Future<void> transmit(RadioPacket packet) async {
    // Radio transmit is fire-and-forget: real RF has no delivery guarantee,
    // so the caller must never see a transmission error. Delivery is
    // confirmed later via ACK/beacon, not via this method's Future.
    //
    // In production SDR mode: modulate + transmit over RF.
    // In simulation: broadcast via Supabase Realtime channel to other testers.
    // Do NOT loopback to self — the sender already has the message in its
    // local state; looping back would trigger false notifications.
    if (_simulatedRadioChannel == null) return;
    try {
      await _simulatedRadioChannel!.sendBroadcastMessage(
        event: 'packet_burst',
        payload: {'packet': packet.toJson()},
      );
    } catch (_) {
      // Offline or transport failure — silently swallow. The message is
      // already in the sender's local state; real-radio delivery semantics
      // mean "best effort, no error back to the UI".
    }
  }

  @override
  Stream<RadioPacket> get receivedPackets => _packetController.stream;

  @override
  Future<double> measureSignalQuality(double frequencyMHz) async {
    return _noiseSimulator.getQuality(frequencyMHz);
  }

  @override
  Future<Map<double, double>> scanAvailableFrequencies(List<double> candidates) async {
    // Simulate a spectrum scan taking ~300ms
    await Future.delayed(const Duration(milliseconds: 300));
    return {for (final f in candidates) f: _noiseSimulator.getQuality(f)};
  }

  @override
  Future<void> switchFrequency(double frequencyMHz) async {
    _activeFrequency = frequencyMHz;
    // Simulate small latency for frequency switch
    await Future.delayed(const Duration(milliseconds: 100));
  }

  @override
  double get activeFrequency => _activeFrequency;

  @override
  double get signalStrengthDbm => _signalStrengthDbm;

  @override
  bool get isConnected => _isConnected;

  @override
  Future<void> dispose() async {
    _scanTimer?.cancel();
    _noiseUpdateTimer?.cancel();
    _bleScanSub?.cancel();
    if (_simulatedRadioChannel != null) {
      await Supabase.instance.client.removeChannel(_simulatedRadioChannel!);
    }
    _simulatedRadioChannel = null;
    _bleScanSub = null;
    await _packetController.close();
    try { await FlutterBluePlus.stopScan(); } catch (_) {}
  }

  // ─── Private Helpers ─────────────────────────────────────────────────────────

  void _simulateIncomingPacket() {
    final packet = RadioPacket(
      packetId: _uuid.v4(),
      fromId:   'sim_friend_${_random.nextInt(9999)}',
      toId:     'me',
      encryptedPayload: 'SIMULATED_ENCRYPTED_DATA_${_random.nextInt(9999)}',
      signature:        'SIMULATED_SIGNATURE',
      timestamp:        DateTime.now().millisecondsSinceEpoch,
      type:             PacketType.beacon,
    );
    _packetController.add(packet);
    _isConnected = true;
    _signalStrengthDbm = -60.0 - _random.nextInt(40).toDouble();
  }

  void _handleBleAdvertisement(ScanResult result) {
    // Process BLE advertisement from a real Veil-enabled device
    // The manufacturer data would contain an encoded RadioPacket fragment
    final manufacturerData = result.advertisementData.manufacturerData;
    if (manufacturerData.isEmpty) return;

    try {
      final bytes = manufacturerData.values.first;
      // Try parsing as packet…
      // In production: reassemble fragmented packets here
      final decoded = utf8.decode(bytes, allowMalformed: true);
      final json = jsonDecode(decoded);
      final packet = RadioPacket.fromJson(json);
      _packetController.add(packet);
    } catch (_) {}
  }

  void _updateSignalStrength() {
    _signalStrengthDbm = -60.0 - _random.nextInt(40).toDouble();
  }
}

// ─── Noise Simulator ──────────────────────────────────────────────────────────

/// Simulates realistic interference patterns for testing.
class _NoiseSimulator {
  final _random = Random();
  final Map<double, double> _noiseMap = {};

  void tick() {
    // Randomly update noise levels
    _noiseMap.updateAll((freq, noise) {
      final delta = (_random.nextDouble() - 0.5) * 0.1;
      return (noise + delta).clamp(0.0, 1.0);
    });
  }

  double getQuality(double frequency) {
    if (!_noiseMap.containsKey(frequency)) {
      // Initialize with random but consistent quality
      _noiseMap[frequency] = 0.4 + _random.nextDouble() * 0.6;
    }
    return _noiseMap[frequency]!;
  }
}
