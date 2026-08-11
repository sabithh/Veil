import 'dart:async';
import 'dart:developer' as developer;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Tracks which users are currently online via Supabase Realtime Presence.
///
/// All authenticated clients join the shared `veil:presence` channel and
/// broadcast their userId. The service exposes a stream of the currently-online
/// user-ID set so the friends list can show a live green dot.
class PresenceService {
  final SupabaseClient _supabase;
  final String _myUserId;

  RealtimeChannel? _channel;
  final StreamController<Set<String>> _controller =
      StreamController<Set<String>>.broadcast();

  PresenceService({
    required SupabaseClient supabase,
    required String myUserId,
  })  : _supabase = supabase,
        _myUserId = myUserId;

  Stream<Set<String>> get onlineUserIds => _controller.stream;

  Future<void> initialize() async {
    final ch = _supabase.channel('veil:presence');

    ch
        .onPresenceSync((_) => _emitState(ch))
        .onPresenceJoin((_) => _emitState(ch))
        .onPresenceLeave((_) => _emitState(ch))
        .subscribe((status, [error]) async {
          if (status == RealtimeSubscribeStatus.subscribed) {
            try {
              await ch.track({
                'user_id': _myUserId,
                'online_at': DateTime.now().toUtc().toIso8601String(),
              });
            } catch (e, st) {
              developer.log('Presence track failed',
                  name: 'PresenceService', error: e, stackTrace: st);
            }
          }
        });

    _channel = ch;
  }

  void _emitState(RealtimeChannel ch) {
    try {
      final ids = <String>{};
      for (final state in ch.presenceState()) {
        for (final presence in state.presences) {
          final uid = presence.payload['user_id'] as String?;
          if (uid != null && uid.isNotEmpty && uid != _myUserId) {
            ids.add(uid);
          }
        }
      }
      _controller.add(ids);
    } catch (e, st) {
      developer.log('Presence state read failed',
          name: 'PresenceService', error: e, stackTrace: st);
    }
  }

  void dispose() {
    if (_channel != null) {
      try {
        _supabase.removeChannel(_channel!);
      } catch (e, st) {
        developer.log('Failed to remove presence channel',
            name: 'PresenceService', error: e, stackTrace: st);
      }
    }
    _controller.close();
  }
}
