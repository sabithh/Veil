import 'dart:async';

// Broadcasts the sender's user ID when the user taps a push notification.
// VeilApp writes to it; _AuthenticatedShellState reads from it.
final _ctrl = StreamController<String>.broadcast();

Stream<String> get notificationTapStream => _ctrl.stream;

void emitNotificationTap(String friendId) => _ctrl.add(friendId);
