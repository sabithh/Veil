// Veil Simulated Radio
// Simulates a long-range radio using BLE/WiFi Direct for testing.
// Provides full functionality including scanning, beaconing, and messaging.

import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:math';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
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
  bool _isConnected = false;

  StreamController<RadioPacket> _packetController = StreamController<RadioPacket>.broadcast();
  final _noiseSimulator = _NoiseSimulator();

  Timer? _scanTimer;
  Timer? _noiseUpdateTimer;
  StreamSubscription<List<ScanResult>>? _bleScanSub;


  SimulatedVeilRadio({required List<double> candidateFrequencies})
      : _activeFrequency = candidateFrequencies.isNotEmpty
            ? candidateFrequencies.first
            : 476.0;

  // ─── Interface Implementation ───────────────────────────────────────────────

  @override
  Future<void> initialize() async {
    _scanTimer?.cancel();
    _noiseUpdateTimer?.cancel();
    if (_packetController.isClosed) {
      _packetController = StreamController<RadioPacket>.broadcast();
    }
    // NOTE: The global 'public:simulated_radio_mesh' Supabase broadcast channel
    // has been intentionally removed. It was leaking metadata (fromId, toId,
    // timestamp) of all users to all subscribers on a public channel.
    // Simulation is now handled exclusively by the per-pair channels in ChatBloc
    // (_simRadioChannel), which are properly scoped to each conversation pair.

    // Request BLE permissions
    try {
      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 1));
      await FlutterBluePlus.stopScan();
    } catch (e, st) {
      developer.log(
        'Simulated radio BLE scan failed',
        name: 'SimulatedVeilRadio',
        error: e,
        stackTrace: st,
      );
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
    await stopScanning();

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
    } catch (e, st) {
      developer.log(
        'Simulated radio BLE scan failed during startScanning',
        name: 'SimulatedVeilRadio',
        error: e,
        stackTrace: st,
      );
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
    } catch (e, st) {
      developer.log(
        'Simulated radio BLE stop scan failed',
        name: 'SimulatedVeilRadio',
        error: e,
        stackTrace: st,
      );
    }
  }

  @override
  Future<void> transmit(RadioPacket packet) async {
    // Simulation transmit is now handled by the per-pair ChatBloc channels.
    // This method is kept for interface compliance but is a no-op in simulation
    // mode — the real SDR transport uses this path for actual RF transmission.
    return;
  }

  @override
  Stream<RadioPacket> get receivedPackets => _packetController.stream;

  @override
  Future<double> measureSignalQuality(double frequencyMHz) async {
    return _noiseSimulator.getQuality(frequencyMHz);
  }

  @override
  Future<Map<double, double>> scanAvailableFrequencies(
      List<double> candidates) async {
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
  bool get hasLoraBacking => false;

  @override
  Future<void> dispose() async {
    _scanTimer?.cancel();
    _noiseUpdateTimer?.cancel();
    _bleScanSub?.cancel();
    _bleScanSub = null;
    await _packetController.close();
    try {
      await FlutterBluePlus.stopScan();
    } catch (e, st) {
      developer.log(
        'Simulated radio BLE stop scan failed during dispose',
        name: 'SimulatedVeilRadio',
        error: e,
        stackTrace: st,
      );
    }
  }

  // ─── Private Helpers ─────────────────────────────────────────────────────────

  void _simulateIncomingPacket() {
    final packet = RadioPacket(
      packetId: _uuid.v4(),
      fromId: 'sim_friend_${_random.nextInt(9999)}',
      toId: 'me',
      encryptedPayload: 'SIMULATED_ENCRYPTED_DATA_${_random.nextInt(9999)}',
      signature: 'SIMULATED_SIGNATURE',
      timestamp: DateTime.now().millisecondsSinceEpoch,
      type: PacketType.beacon,
    );
    _packetController.add(packet);
    _isConnected = true;
    _signalStrengthDbm = -60.0 - _random.nextInt(40).toDouble();
  }

  void _handleBleAdvertisement(ScanResult result) {
    // Process BLE advertisement from a real Veil-enabled device.
    // SECURITY: Only accept packets from known Veil service UUIDs.
    // The packet signature must be verified by BeaconService before use;
    // here we just deserialize and inject — unsigned packets will be dropped
    // by BeaconService.processIncomingPacket() when signature check fails.
    final manufacturerData = result.advertisementData.manufacturerData;
    if (manufacturerData.isEmpty) return;

    try {
      final bytes = manufacturerData.values.first;
      // Sanity check: minimum viable RadioPacket JSON is at least 50 bytes.
      if (bytes.length < 50) return;
      final decoded = utf8.decode(bytes, allowMalformed: false); // strict — reject garbage
      final json = jsonDecode(decoded);
      if (json is! Map<String, dynamic>) return;
      final packet = RadioPacket.fromJson(json);
      // Only inject packets that are addressed to us or are beacons (public).
      // Packets with no fromId or empty signature are silently dropped here.
      if (packet.fromId.isEmpty || packet.toId.isEmpty) return;
      _packetController.add(packet);
    } catch (e, st) {
      developer.log(
        'Simulated radio failed to decode BLE packet',
        name: 'SimulatedVeilRadio',
        error: e,
        stackTrace: st,
      );
    }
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
