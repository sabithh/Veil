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
import 'dart:developer' as developer;

import '../protocol/packet.dart';
import 'radio_manager.dart';

class CompositeRadio implements VeilRadioInterface {
  // Increased from 2048 to 8192 to reduce false-duplicate risk when packets
  // arrive out-of-order across multiple transports. With 8192 entries, a 
  // deduplication window easily covers a typical chat session's packet volume.
  static const int _maxSeenIds = 8192;

  final List<VeilRadioInterface> _radios;
  StreamController<RadioPacket> _controller = StreamController<RadioPacket>.broadcast();
  // Bounded LinkedHashSet — preserves insertion order so we can evict oldest.
  final LinkedHashSet<String> _seenIds = LinkedHashSet<String>();
  final List<StreamSubscription<RadioPacket>> _subs = [];
  bool _isInitialized = false;
  bool _isDisposed = false;
  Future<void> _initializeQueue = Future.value();

  CompositeRadio(this._radios);

  @override
  Future<void> initialize() async {
    final task = _initializeQueue.then((_) async {
      if (_isInitialized) return;
      _isDisposed = false;
      if (_controller.isClosed) {
        _controller = StreamController<RadioPacket>.broadcast();
      }
      for (final r in _radios) {
        try {
          await r.initialize();
        } catch (e, st) {
          developer.log(
            'Composite child initialize failed',
            name: 'CompositeRadio',
            error: e,
            stackTrace: st,
          );
        }
      }
      for (final r in _radios) {
        _subs.add(r.receivedPackets.listen(_dedupAndForward));
      }
      _isInitialized = true;
    });

    _initializeQueue = task.catchError((e, st) {
      developer.log('Initialization queue failed', name: 'CompositeRadio', error: e, stackTrace: st);
    });
    await task;
  }

  void _dedupAndForward(RadioPacket p) {
    if (_isDisposed) return;
    if (_seenIds.contains(p.packetId)) return;
    if (_seenIds.length >= _maxSeenIds) {
      _seenIds.remove(_seenIds.first); // evict oldest
    }
    _seenIds.add(p.packetId);
    try {
      _controller.add(p);
    } catch (e, st) {
      // Ignore late emissions during teardown.
      developer.log('Failed to add packet to controller', name: 'CompositeRadio', error: e, stackTrace: st);
    }
  }

  @override
  Future<void> startScanning() async {
    for (final r in _radios) {
      try {
        await r.startScanning();
      } catch (e, st) {
        developer.log(
          'Composite child startScanning failed',
          name: 'CompositeRadio',
          error: e,
          stackTrace: st,
        );
      }
    }
  }

  @override
  Future<void> stopScanning() async {
    for (final r in _radios) {
      try {
        await r.stopScanning();
      } catch (e, st) {
        developer.log(
          'Composite child stopScanning failed',
          name: 'CompositeRadio',
          error: e,
          stackTrace: st,
        );
      }
    }
  }

  @override
  Future<void> transmit(RadioPacket packet) async {
    // Send on every backing transport. Each is best-effort.
    await Future.wait(
      _radios.map((r) async {
        try {
          await r.transmit(packet);
        } catch (e, st) {
          developer.log(
            'Composite child transmit failed',
            name: 'CompositeRadio',
            error: e,
            stackTrace: st,
          );
        }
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
  Future<Map<double, double>> scanAvailableFrequencies(
      List<double> candidates) async {
    if (_radios.isEmpty) return {for (final f in candidates) f: 0.0};
    return _radios.first.scanAvailableFrequencies(candidates);
  }

  @override
  Future<void> switchFrequency(double frequencyMHz) async {
    for (final r in _radios) {
      try {
        await r.switchFrequency(frequencyMHz);
      } catch (e, st) {
        developer.log(
          'Composite child switchFrequency failed',
          name: 'CompositeRadio',
          error: e,
          stackTrace: st,
        );
      }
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
  bool get hasLoraBacking => _radios.any((r) => r.hasLoraBacking);

  @override
  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
    for (final r in _radios) {
      try {
        await r.dispose();
      } catch (e, st) {
        developer.log(
          'Composite child dispose failed',
          name: 'CompositeRadio',
          error: e,
          stackTrace: st,
        );
      }
    }
    await _controller.close();
    _isInitialized = false;
  }
}
