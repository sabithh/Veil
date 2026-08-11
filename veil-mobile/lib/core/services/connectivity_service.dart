// Veil Connectivity Service
// Wraps connectivity_plus and exposes a simple online/offline stream.
// Drives the chat transport choice: internet -> online mode, no internet -> radio.

import 'dart:async';
import 'dart:developer' as developer;
import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectivityService {
  final Connectivity _connectivity;
  final StreamController<bool> _controller =
      StreamController<bool>.broadcast();

  StreamSubscription<ConnectivityResult>? _sub;
  bool _isOnline = false;
  bool _initialized = false;

  ConnectivityService({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    try {
      final result = await _connectivity.checkConnectivity();
      _isOnline = _resultToOnline(result);
    } catch (e, st) {
      developer.log('Failed to check initial connectivity', name: 'ConnectivityService', error: e, stackTrace: st);
      _isOnline = false;
    }
    _controller.add(_isOnline);

    _sub = _connectivity.onConnectivityChanged.listen((result) {
      final next = _resultToOnline(result);
      if (next != _isOnline) {
        _isOnline = next;
        _controller.add(_isOnline);
      }
    });
  }

  static bool _resultToOnline(ConnectivityResult r) =>
      r != ConnectivityResult.none;

  bool get isOnline => _isOnline;

  Stream<bool> get isOnlineStream => _controller.stream;

  Future<void> dispose() async {
    await _sub?.cancel();
    await _controller.close();
  }
}
