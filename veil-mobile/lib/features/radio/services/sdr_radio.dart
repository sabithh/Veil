// Veil SDR Radio — production transport
// Talks to an external LoRa module (TTGO T-Beam / Heltec LoRa 32) over a
// USB-OTG serial link. Once paired (which still needs internet), Veil never
// touches the network again — this radio is the carrier for every message,
// ACK, and beacon over 433/868/915 MHz LoRa, range up to ~10 km LOS with
// the stock antenna (and several × that with a directional one).
//
// ─── Wire protocol (host ⇄ firmware) ─────────────────────────────────────────
// Newline-delimited JSON in both directions. The firmware on the LoRa MCU
// implements the matching state machine.
//
// Host → Firmware:
//   {"cmd":"freq","value":868.0}                      switch active frequency
//   {"cmd":"tx","data":"<base64-RadioPacket-json>"}   transmit one packet
//   {"cmd":"scan","freqs":[868.0,915.0]}              quality-scan a list
//   {"cmd":"hello"}                                   handshake / liveness
//
// Firmware → Host:
//   {"type":"rx","data":"<base64>","rssi":-72}        inbound LoRa packet
//   {"type":"rssi","value":-78}                       periodic noise floor
//   {"type":"scan","freq":868.0,"q":0.83}             scan result entry
//   {"type":"ready","fw":"veil-fw 1.0"}               firmware boot banner
//
// Anything we can't parse (UART noise, MCU boot logs) is dropped silently —
// the radio must never crash because of garbage on the line.

import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:usb_serial/usb_serial.dart';

import '../protocol/packet.dart';
import 'radio_manager.dart';

class SdrVeilRadio implements VeilRadioInterface {
  // ─── Serial config ─────────────────────────────────────────────────────────
  // 115200/8N1 — what every TTGO T-Beam / Heltec LoRa 32 firmware speaks by
  // default. The firmware can override this in its boot banner if needed.
  static const int _baudRate = 115200;

  // USB VIDs of UART bridge chips found on every consumer LoRa dev board.
  // We use these for confidence-boosting only — any usable serial device is
  // tried as a fallback so a board with an unusual bridge still works.
  //   0x10C4 — Silicon Labs CP210x  (T-Beam, most Heltec variants)
  //   0x1A86 — WCH CH340 / CH9102   (newer Heltec, generic ESP32 boards)
  //   0x0403 — FTDI FT232           (older boards, dev breakouts)
  static const Set<int> knownLoraVids = {0x10C4, 0x1A86, 0x0403};

  double _activeFrequency;
  double _signalStrengthDbm = -95.0; // before we hear anything
  bool _isConnected = false;

  UsbPort? _port;
  StreamSubscription<Uint8List>? _byteSub;
  StreamSubscription<UsbEvent>? _usbEventSub;
  StreamController<RadioPacket> _packets = StreamController<RadioPacket>.broadcast();
  // Line buffer: serial is a stream, so we accumulate bytes and split on '\n'
  // to recover JSON frames. UART noise / partial frames stay buffered until
  // either the next newline arrives or we drop them on close.
  final _rxBuffer = StringBuffer();
  Future<void> _initializeQueue = Future.value();
  bool _isInitialized = false;

  // Latest scan result, populated by scan replies from firmware.
  final Map<double, double> _scanCache = {};

  SdrVeilRadio({required List<double> candidateFrequencies})
      : _activeFrequency = candidateFrequencies.isNotEmpty
            ? candidateFrequencies.first
            : 868.0;

  // ─── Lifecycle ─────────────────────────────────────────────────────────────

  @override
  Future<void> initialize() async {
    final task = _initializeQueue.then((_) async {
      if (_isInitialized) return;
      if (_packets.isClosed) {
        _packets = StreamController<RadioPacket>.broadcast();
      }
      await _openPort();
      // React to hot-plug — user yanks the cable, we tear down; replug, we
      // reconnect automatically without restarting the app.
      await _usbEventSub?.cancel();
      _usbEventSub = UsbSerial.usbEventStream?.listen((evt) async {
        if (evt.event == UsbEvent.ACTION_USB_ATTACHED && _port == null) {
          await _openPort();
        } else if (evt.event == UsbEvent.ACTION_USB_DETACHED) {
          await _closePort();
        }
      });
      _isInitialized = true;
    });

    _initializeQueue = task.catchError((e, st) {
      developer.log('Initialization queue failed', name: 'SdrVeilRadio', error: e, stackTrace: st);
    });
    await task;
  }

  Future<void> _openPort() async {
    final device = await _findLoraDevice();
    if (device == null) return;

    final port = await device.create();
    if (port == null) return;
    if (!(await port.open())) return;

    await port.setDTR(true);
    await port.setRTS(true);
    await port.setPortParameters(
      _baudRate,
      UsbPort.DATABITS_8,
      UsbPort.STOPBITS_1,
      UsbPort.PARITY_NONE,
    );

    // Buffer raw bytes ourselves and split on '\n' so we never process a
    // half-arrived JSON frame. UART boot logs / partial frames stay in the
    // buffer until a newline lands or we tear the port down.
    final inputStream = port.inputStream;
    if (inputStream == null) {
      await port.close();
      return;
    }
    _byteSub = inputStream.listen(
      _onSerialBytes,
      onError: (e, st) => developer.log('SDR byte error',
          name: 'SdrVeilRadio', error: e, stackTrace: st),
    );

    _port = port;

    // Push initial frequency to the firmware so we are receiving on the
    // pair's primary channel from the very first millisecond.
    await _sendCommand({'cmd': 'freq', 'value': _activeFrequency});
    await _sendCommand({'cmd': 'hello'});
  }

  void _onSerialBytes(Uint8List bytes) {
    _rxBuffer.write(utf8.decode(bytes, allowMalformed: true));
    while (true) {
      final s = _rxBuffer.toString();
      final eol = s.indexOf('\n');
      if (eol < 0) return;
      final line = s.substring(0, eol);
      _rxBuffer
        ..clear()
        ..write(s.substring(eol + 1));
      _handleLine(line);
    }
  }

  Future<void> _closePort() async {
    _isConnected = false;
    await _byteSub?.cancel();
    _byteSub = null;
    _rxBuffer.clear();
    final p = _port;
    _port = null;
    if (p != null) {
      try {
        await p.close();
      } catch (e, st) {
        developer.log(
          'Failed to close SDR serial port',
          name: 'SdrVeilRadio',
          error: e,
          stackTrace: st,
        );
      }
    }
  }

  /// Pick a sensible USB device. Prefer known LoRa UART VIDs; otherwise
  /// fall back to the first connected USB serial device (still likely to be
  /// the LoRa board if the user just plugged it in).
  static Future<UsbDevice?> _findLoraDevice() async {
    final List<UsbDevice> devices;
    try {
      devices = await UsbSerial.listDevices();
    } catch (e, st) {
      developer.log(
        'Failed to list USB devices',
        name: 'SdrVeilRadio',
        error: e,
        stackTrace: st,
      );
      return null;
    }
    if (devices.isEmpty) return null;

    for (final d in devices) {
      final vid = d.vid;
      if (vid != null && knownLoraVids.contains(vid)) return d;
    }
    return devices.first;
  }

  // ─── RX path ───────────────────────────────────────────────────────────────

  void _handleLine(String line) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) return;
    Map<String, dynamic> json;
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map<String, dynamic>) return;
      json = decoded;
    } catch (e, st) {
      developer.log(
        'SDR line parse failed (likely MCU boot logs or debug print)',
        name: 'SdrVeilRadio',
        error: e,
        stackTrace: st,
      );
      // MCU boot logs, debug prints, partial frames — drop.
      return;
    }

    switch (json['type']) {
      case 'rx':
        _handleRx(json);
      case 'rssi':
        final v = (json['value'] as num?)?.toDouble();
        if (v != null) _signalStrengthDbm = v;
      case 'scan':
        final f = (json['freq'] as num?)?.toDouble();
        final q = (json['q'] as num?)?.toDouble();
        if (f != null && q != null) _scanCache[f] = q;
      case 'ready':
        _isConnected = true;
        developer.log('LoRa firmware ready: ${json['fw']}',
            name: 'SdrVeilRadio');
    }
  }

  void _handleRx(Map<String, dynamic> json) {
    final dataB64 = json['data'] as String?;
    if (dataB64 == null) return;
    try {
      final packetJson = jsonDecode(utf8.decode(base64Decode(dataB64)))
          as Map<String, dynamic>;
      final packet = RadioPacket.fromJson(packetJson);
      _packets.add(packet);
      _isConnected = true;
      final rssi = (json['rssi'] as num?)?.toDouble();
      if (rssi != null) _signalStrengthDbm = rssi;
    } catch (e, st) {
      developer.log('Bad LoRa frame',
          name: 'SdrVeilRadio', error: e, stackTrace: st);
    }
  }

  // ─── TX path ───────────────────────────────────────────────────────────────

  @override
  Future<void> transmit(RadioPacket packet) async {
    final dataB64 = base64Encode(utf8.encode(jsonEncode(packet.toJson())));
    await _sendCommand({
      'cmd': 'tx',
      'data': dataB64,
    });
  }

  Future<void> _sendCommand(Map<String, dynamic> cmd) async {
    final port = _port;
    if (port == null) return;
    try {
      final line = '${jsonEncode(cmd)}\n';
      await port.write(Uint8List.fromList(utf8.encode(line)));
    } catch (e) {
      developer.log('SDR write failed', name: 'SdrVeilRadio', error: e);
    }
  }

  // ─── Scanning ──────────────────────────────────────────────────────────────

  @override
  Future<void> startScanning() async {
    // The firmware is always listening on the active frequency once we're
    // booted; nothing extra to do here. We keep this no-op to satisfy the
    // interface contract.
  }

  @override
  Future<void> stopScanning() async {/* no-op */}

  @override
  Future<double> measureSignalQuality(double frequencyMHz) async {
    // Cached if firmware has reported it, otherwise derive from current RSSI.
    final cached = _scanCache[frequencyMHz];
    if (cached != null) return cached;
    return _rssiToQuality(_signalStrengthDbm);
  }

  @override
  Future<Map<double, double>> scanAvailableFrequencies(
      List<double> candidates) async {
    // Ask the firmware to do a noise-floor sweep. We wait briefly for results
    // to arrive on the RX path, then return whatever we have. Anything not
    // reported back gets a conservative default so caller logic doesn't break.
    await _sendCommand({'cmd': 'scan', 'freqs': candidates});
    await Future.delayed(const Duration(milliseconds: 600));
    return {
      for (final f in candidates) f: _scanCache[f] ?? 0.5,
    };
  }

  static double _rssiToQuality(double dbm) {
    // Map -120..-50 dBm → 0..1. Real LoRa link budgets:
    //   ≥ -70 dBm  excellent
    //   -100 dBm   marginal but still decodable
    //   ≤ -120 dBm essentially noise
    final clamped = dbm.clamp(-120.0, -50.0);
    return (clamped + 120.0) / 70.0;
  }

  @override
  Future<void> switchFrequency(double frequencyMHz) async {
    _activeFrequency = frequencyMHz;
    await _sendCommand({'cmd': 'freq', 'value': frequencyMHz});
  }

  // ─── Read-only state ───────────────────────────────────────────────────────

  @override
  Stream<RadioPacket> get receivedPackets => _packets.stream;

  @override
  double get activeFrequency => _activeFrequency;

  @override
  double get signalStrengthDbm => _signalStrengthDbm;

  @override
  bool get isConnected => _isConnected && _port != null;

  @override
  bool get hasLoraBacking => true;

  // ─── Dispose ───────────────────────────────────────────────────────────────

  @override
  Future<void> dispose() async {
    await _usbEventSub?.cancel();
    _usbEventSub = null;
    await _closePort();
    await _packets.close();
    // Create a new controller for potential re-initialization
    _packets = StreamController<RadioPacket>.broadcast();
    _isInitialized = false;
  }
}
