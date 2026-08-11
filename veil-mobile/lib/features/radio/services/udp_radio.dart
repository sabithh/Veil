// Veil UDP Radio
// Local-network transport for true offline operation: two devices on the same
// Wi-Fi (or hotspot) exchange RadioPackets via UDP broadcast — no internet, no
// Supabase, no router-crossing. This is the "offline mode" transport that
// actually works without any infrastructure.
//
// Wire format: UTF-8 JSON of `RadioPacket.toJson()` in a single datagram.
// Limited broadcast (255.255.255.255) stays on the local link — packets do
// not cross routers. Self-echo is filtered by the ChatBloc layer (fromId).

import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:typed_data';

import '../protocol/packet.dart';
import 'radio_manager.dart';

class UdpVeilRadio implements VeilRadioInterface {
  static const int _port = 53737; // Veil-specific UDP port

  // Limited broadcast (255.255.255.255) is dropped by many consumer routers
  // and on emulators with bridged networks. Sending to common subnet
  // broadcast addresses as well dramatically improves reach on real LANs.
  // None of these escape the local network — 255 is the per-subnet broadcast
  // octet and never crosses a router.
  static const List<String> _broadcastAddrs = [
    '255.255.255.255',
    '192.168.0.255',
    '192.168.1.255',
    '192.168.43.255', // Android tether default
    '192.168.49.255', // WiFi Direct default
    '10.0.0.255',
    '10.0.2.255', // Android emulator subnet
    '172.16.0.255',
  ];

  double _activeFrequency;
  final double _signalStrengthDbm = -65.0;
  bool _isConnected = false;

  RawDatagramSocket? _socket;
  StreamSubscription<RawSocketEvent>? _socketSub;
  StreamController<RadioPacket> _packets = StreamController<RadioPacket>.broadcast();

  UdpVeilRadio({required List<double> candidateFrequencies})
      : _activeFrequency = candidateFrequencies.isNotEmpty
            ? candidateFrequencies.first
            : 476.0;

  @override
  Future<void> initialize() async {
    if (_packets.isClosed) {
      _packets = StreamController<RadioPacket>.broadcast();
    }
    try {
      _socket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        _port,
        reuseAddress: true,
        reusePort: false,
      );
      _socket!.broadcastEnabled = true;
      _socketSub = _socket!.listen(
        _onSocketEvent,
        onError: (e, st) {
          _isConnected = false;
          developer.log(
            'UDP socket stream error',
            name: 'UdpVeilRadio',
            error: e,
            stackTrace: st,
          );
        },
      );
    } catch (e) {
      // Port in use, permission denied, or platform issue — UDP unavailable.
      _isConnected = false;
      // The composite radio will rely on the other transport.
      developer.log('UDP radio bind failed', name: 'UdpVeilRadio', error: e);
      _socket = null;
    }
  }

  void _onSocketEvent(RawSocketEvent event) {
    if (event != RawSocketEvent.read) return;
    final s = _socket;
    if (s == null) return;
    final dg = s.receive();
    if (dg == null) return;

    try {
      final json = jsonDecode(utf8.decode(dg.data, allowMalformed: false));
      if (json is! Map<String, dynamic>) return;
      final packet = RadioPacket.fromJson(json);
      _isConnected = true;
      _packets.add(packet);
    } catch (_) {
      // Random datagrams from other apps on the same port — ignore.
    }
  }

  @override
  Future<void> startScanning() async {/* no-op for UDP — already listening */}

  @override
  Future<void> stopScanning() async {/* no-op */}

  @override
  Future<void> transmit(RadioPacket packet) async {
    final s = _socket;
    if (s == null) return;
    try {
      final bytes =
          Uint8List.fromList(utf8.encode(jsonEncode(packet.toJson())));
      // Fan out to limited broadcast and common subnet broadcasts. Each send
      // is independent — if one address is unreachable the others still go.
      for (final addr in _broadcastAddrs) {
        try {
          s.send(bytes, InternetAddress(addr), _port);
        } catch (e, st) {
          developer.log(
            'UDP broadcast send failed to $addr',
            name: 'UdpVeilRadio',
            error: e,
            stackTrace: st,
          );
        }
      }
    } catch (e, st) {
      developer.log(
        'UDP radio transmit failed',
        name: 'UdpVeilRadio',
        error: e,
        stackTrace: st,
      );
    }
  }

  @override
  Stream<RadioPacket> get receivedPackets => _packets.stream;

  @override
  Future<double> measureSignalQuality(double frequencyMHz) async => 0.85;

  @override
  Future<Map<double, double>> scanAvailableFrequencies(
          List<double> candidates) async =>
      {for (final f in candidates) f: 0.85};

  @override
  Future<void> switchFrequency(double frequencyMHz) async {
    _activeFrequency = frequencyMHz;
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
    await _socketSub?.cancel();
    _socket?.close();
    _socket = null;
    await _packets.close();
  }
}
