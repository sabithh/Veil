// Tests for the QR pairing SAS (Short Auth String).

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:veil_mobile/core/crypto/encryptor.dart';
import 'package:veil_mobile/features/pairing/services/key_exchange_service.dart';

void main() {
  group('SAS verification', () {
    test('same key always produces the same 6-digit code', () async {
      final key = VeilEncryptor.generateKey();
      final a = await KeyExchangeService.computeSas(key);
      final b = await KeyExchangeService.computeSas(key);
      expect(a, equals(b));
      // Format: "XXX YYY"
      expect(RegExp(r'^\d{3} \d{3}$').hasMatch(a), isTrue);
    });

    test('different keys produce different codes (almost always)', () async {
      // 1-in-1M collision odds; running a handful is effectively zero.
      final keyA = VeilEncryptor.generateKey();
      final keyB = VeilEncryptor.generateKey();
      final a = await KeyExchangeService.computeSas(keyA);
      final b = await KeyExchangeService.computeSas(keyB);
      expect(a, isNot(equals(b)));
    });

    test('flipping a single bit in the key changes the SAS', () async {
      final key = VeilEncryptor.generateKey();
      final tampered = Uint8List.fromList(key);
      tampered[0] ^= 0x01; // flip 1 bit
      final a = await KeyExchangeService.computeSas(key);
      final b = await KeyExchangeService.computeSas(tampered);
      expect(a, isNot(equals(b)));
    });
  });
}
