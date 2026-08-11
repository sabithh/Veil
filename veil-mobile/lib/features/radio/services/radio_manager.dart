// Veil Radio Interface — Abstract Base
// All radio implementations implement this contract.

import 'dart:async';
import 'dart:developer' as developer;
import 'package:usb_serial/usb_serial.dart';
import '../protocol/packet.dart';
import 'composite_radio.dart';
import 'sdr_radio.dart';
import 'simulated_radio.dart';
import 'udp_radio.dart';
export 'simulated_radio.dart';

/// Abstract radio interface for Veil.
/// Two implementations: SimulatedVeilRadio (for dev/test) and SdrVeilRadio (production).
abstract class VeilRadioInterface {
  /// Initialize the radio hardware/stack.
  Future<void> initialize();

  /// Start scanning for incoming packets.
  Future<void> startScanning();

  /// Stop scanning.
  Future<void> stopScanning();

  /// Transmit a packet on the current active frequency.
  Future<void> transmit(RadioPacket packet);

  /// Stream of received and decoded packets.
  Stream<RadioPacket> get receivedPackets;

  /// Measure signal quality on a given frequency (0.0 = worst, 1.0 = best).
  Future<double> measureSignalQuality(double frequencyMHz);

  /// Scan all candidate frequencies and return those that appear clear.
  Future<Map<double, double>> scanAvailableFrequencies(List<double> candidates);

  /// Switch the active transmit/receive frequency.
  Future<void> switchFrequency(double frequencyMHz);

  /// Get the currently active frequency.
  double get activeFrequency;

  /// Get the current signal strength in dBm.
  double get signalStrengthDbm;

  /// Whether this radio is currently connected (receiving beacons).
  bool get isConnected;

  /// True if any underlying transport is real LoRa hardware.
  /// Used by the voice pipeline to pick a low-bitrate codec.
  bool get hasLoraBacking => false;

  /// Release all resources.
  Future<void> dispose();
}

/// Factory — returns the appropriate radio implementation.
///
/// Mode selection:
///   ─ LoRa USB-OTG hardware attached → SdrVeilRadio (production, real radio)
///   ─ No SDR present                 → CompositeRadio(UDP + Supabase) for dev/test
class VeilRadioFactory {
  /// Returns true if a USB-OTG serial device is attached and looks like a
  /// LoRa dev board (T-Beam / Heltec). Cheap call — just enumerates the USB
  /// bus, no port is opened.
  static Future<bool> detectSdrHardware() async {
    try {
      final devices = await UsbSerial.listDevices();
      if (devices.isEmpty) return false;
      // Any USB serial device is a candidate; known LoRa UART VIDs are a
      // strong signal but we don't gate on them — an unknown bridge chip
      // attached to a real LoRa board should still be picked up.
      return true;
    } catch (e, st) {
      // iOS / desktop / plugin not available — no SDR.
      developer.log('Hardware detection failed or unavailable', name: 'VeilRadioFactory', error: e, stackTrace: st);
      return false;
    }
  }

  static Future<VeilRadioInterface> create(List<double> frequencies) async {
    if (await detectSdrHardware()) {
      // Production path: real LoRa radio over USB-OTG. No internet, no Wi-Fi,
      // no Bluetooth involved once we're past pairing.
      return SdrVeilRadio(candidateFrequencies: frequencies);
    }
    // Dev/test path: simulate the radio over local network transports.
    //   ─ UDP broadcast: works on local Wi-Fi/hotspot without internet
    //   ─ Simulated (Supabase Realtime): works whenever internet is available
    // CompositeRadio merges them with packetId dedup so peers reachable on
    // both don't see duplicates.
    return CompositeRadio([
      UdpVeilRadio(candidateFrequencies: frequencies),
      SimulatedVeilRadio(candidateFrequencies: frequencies),
    ]);
  }
}
