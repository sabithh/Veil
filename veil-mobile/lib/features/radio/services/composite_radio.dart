// Veil Composite Radio
// Wraps multiple VeilRadioInterface instances and treats them as one logical
// radio. Transmits on every backing radio (best-effort) and merges incoming
// packets with packetId-based deduplication so a peer reachable over both
// transports doesn't appear twice.
//
// Today's stack: [UdpVeilRadio, SimulatedVeilRadio]
//   ─ UDP: works on local Wi-Fi without internet (true offline mode)
//   ─ Simulated (Supabase Realtime): works whenever internet is available
// One device on each transport is enough for a packet to land.

import 'dart:async';
import 'dart:collection';

import '../protocol/packet.dart';
import 'radio_manager.dart';

class CompositeRadio implements VeilRadioInterface {
  static const int _maxSeenIds = 2048;

  final List<VeilRadioInterface> _radios;
  final _controller = StreamController<RadioPacket>.broadcast();
  // Bounded LinkedHashSet — preserves insertion order so we can evict oldest.
  final LinkedHashSet<String> _seenIds = LinkedHashSet<String>();
  final List<StreamSubscription<RadioPacket>> _subs = [];

  CompositeRadio(this._radios);

  @override
  Future<void> initialize() async {
    for (final r in _radios) {
      try { await r.initialize(); } catch (_) {}
    }
    for (final r in _radios) {
      _subs.add(r.receivedPackets.listen(_dedupAndForward));
    }
  }

  void _dedupAndForward(RadioPacket p) {
    if (_seenIds.contains(p.packetId)) return;
    if (_seenIds.length >= _maxSeenIds) {
      _seenIds.remove(_seenIds.first); // evict oldest
    }
    _seenIds.add(p.packetId);
    _controller.add(p);
  }

  @override
  Future<void> startScanning() async {
    for (final r in _radios) {
      try { await r.startScanning(); } catch (_) {}
    }
  }

  @override
  Future<void> stopScanning() async {
    for (final r in _radios) {
      try { await r.stopScanning(); } catch (_) {}
    }
  }

  @override
  Future<void> transmit(RadioPacket packet) async {
    // Send on every backing transport. Each is best-effort.
    await Future.wait(
      _radios.map((r) async {
        try { await r.transmit(packet); } catch (_) {}
      }),
      eagerError: false,
    );
  }

  @override
  Stream<RadioPacket> get receivedPackets => _controller.stream;

  @override
  Future<double> measureSignalQuality(double frequencyMHz) async {
    if (_radios.isEmpty) return 0.0;
    return _radios.first.measureSignalQuality(frequencyMHz);
  }

  @override
  Future<Map<double, double>> scanAvailableFrequencies(List<double> candidates) async {
    if (_radios.isEmpty) return { for (final f in candidates) f: 0.0 };
    return _radios.first.scanAvailableFrequencies(candidates);
  }

  @override
  Future<void> switchFrequency(double frequencyMHz) async {
    for (final r in _radios) {
      try { await r.switchFrequency(frequencyMHz); } catch (_) {}
    }
  }

  @override
  double get activeFrequency =>
      _radios.isEmpty ? 0.0 : _radios.first.activeFrequency;

  @override
  double get signalStrengthDbm =>
      _radios.isEmpty ? -120.0 : _radios.first.signalStrengthDbm;

  @override
  bool get isConnected => _radios.any((r) => r.isConnected);

  @override
  Future<void> dispose() async {
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
    for (final r in _radios) {
      try { await r.dispose(); } catch (_) {}
    }
    await _controller.close();
  }
}
