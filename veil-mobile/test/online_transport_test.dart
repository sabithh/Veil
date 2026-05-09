// Pure-Dart tests for OnlineTransport frame serialization.

import 'package:flutter_test/flutter_test.dart';
import 'package:veil_mobile/features/chat/services/online_transport.dart';

void main() {
  group('OnlineMessageFrame', () {
    test('round-trips through toJson / fromJson', () {
      final original = OnlineMessageFrame(
        packetId: 'pkt-1',
        fromId: 'alice',
        toId: 'bob',
        timestamp: 1700000000000,
        encryptedPayload: 'BASE64_CT',
        signature: 'BASE64_SIG',
      );
      final round = OnlineMessageFrame.fromJson(original.toJson());
      expect(round.packetId,         equals(original.packetId));
      expect(round.fromId,           equals(original.fromId));
      expect(round.toId,             equals(original.toId));
      expect(round.timestamp,        equals(original.timestamp));
      expect(round.encryptedPayload, equals(original.encryptedPayload));
      expect(round.signature,        equals(original.signature));
    });
  });

  group('OnlineTypingFrame', () {
    test('round-trips with cleared=false', () {
      final f = OnlineTypingFrame(
        sessionId: 's1', seq: 5,
        fromId: 'a', toId: 'b', timestamp: 1, encryptedPayload: 'x',
        signature: 'sig', cleared: false,
      );
      final r = OnlineTypingFrame.fromJson(f.toJson());
      expect(r.cleared, isFalse);
      expect(r.seq, 5);
      expect(r.encryptedPayload, 'x');
    });

    test('round-trips with cleared=true and empty payload', () {
      final f = OnlineTypingFrame(
        sessionId: 's1', seq: 999,
        fromId: 'a', toId: 'b', timestamp: 1, encryptedPayload: '',
        signature: 'sig', cleared: true,
      );
      final r = OnlineTypingFrame.fromJson(f.toJson());
      expect(r.cleared, isTrue);
      expect(r.encryptedPayload, '');
    });
  });

  group('OnlineAckFrame', () {
    test('round-trips through toJson / fromJson', () {
      final f = OnlineAckFrame(
        originalId: 'pkt-1', fromId: 'a', toId: 'b',
        timestamp: 1, signature: 'sig',
      );
      final r = OnlineAckFrame.fromJson(f.toJson());
      expect(r.originalId, 'pkt-1');
      expect(r.signature,  'sig');
    });
  });
}
