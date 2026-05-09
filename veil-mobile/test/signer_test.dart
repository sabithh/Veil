// Ed25519 sign/verify tests for VeilSigner.

import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veil_mobile/core/crypto/signer.dart';

void main() {
  group('VeilSigner', () {
    late SimpleKeyPair keyPair;
    late String publicKeyB64;

    setUp(() async {
      keyPair = await Ed25519().newKeyPair();
      final pub = await keyPair.extractPublicKey();
      publicKeyB64 = base64Encode(pub.bytes);
    });

    test('sign then verify returns true for the same message', () async {
      final msg = Uint8List.fromList(utf8.encode('hello veil'));
      final sig = await VeilSigner.sign(msg, keyPair);
      final ok = await VeilSigner.verify(
        message: msg,
        signatureBase64: sig,
        publicKeyBase64: publicKeyB64,
      );
      expect(ok, isTrue);
    });

    test('verify returns false for a tampered message', () async {
      final msg = Uint8List.fromList(utf8.encode('hello veil'));
      final tampered = Uint8List.fromList(utf8.encode('hello vell'));
      final sig = await VeilSigner.sign(msg, keyPair);
      final ok = await VeilSigner.verify(
        message: tampered,
        signatureBase64: sig,
        publicKeyBase64: publicKeyB64,
      );
      expect(ok, isFalse);
    });

    test('verify returns false for a different keypair', () async {
      final msg = Uint8List.fromList(utf8.encode('hello veil'));
      final sig = await VeilSigner.sign(msg, keyPair);

      final other = await Ed25519().newKeyPair();
      final otherPub = await other.extractPublicKey();
      final otherPubB64 = base64Encode(otherPub.bytes);

      final ok = await VeilSigner.verify(
        message: msg,
        signatureBase64: sig,
        publicKeyBase64: otherPubB64,
      );
      expect(ok, isFalse);
    });

    test('verify returns false for an invalid signature payload', () async {
      final ok = await VeilSigner.verify(
        message: Uint8List.fromList(utf8.encode('msg')),
        signatureBase64: 'not-base64!!',
        publicKeyBase64: publicKeyB64,
      );
      expect(ok, isFalse);
    });

    test('packetSigningBytes is deterministic and order-sensitive', () {
      final a = VeilSigner.packetSigningBytes(
        packetId: 'p1', fromId: 'a', toId: 'b',
        timestamp: 1000, encryptedPayload: 'ct',
      );
      final b = VeilSigner.packetSigningBytes(
        packetId: 'p1', fromId: 'a', toId: 'b',
        timestamp: 1000, encryptedPayload: 'ct',
      );
      expect(a, equals(b));

      // Swap from/to → bytes must differ.
      final swapped = VeilSigner.packetSigningBytes(
        packetId: 'p1', fromId: 'b', toId: 'a',
        timestamp: 1000, encryptedPayload: 'ct',
      );
      expect(a, isNot(equals(swapped)));
    });
  });
}
