// Veil Service Locator (GetIt)
// Boots the radio stack after authentication.

import 'dart:developer' as developer;
import 'package:get_it/get_it.dart';
import '../../features/radio/services/radio_manager.dart';

import '../../features/radio/services/beacon_service.dart';
import '../../features/radio/services/mesh_router.dart';
import '../../features/chat/bloc/chat_bloc.dart';
import '../../features/chat/services/online_transport.dart';
import '../../features/voice/services/voice_service.dart';
import '../../features/expression/services/expression_service.dart';
import '../crypto/key_manager.dart';
import '../constants/frequencies.dart';
import '../storage/local_db.dart';

import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/notification_service.dart';
import '../services/connectivity_service.dart';
import '../services/presence_service.dart';
import '../services/push_service.dart';
import '../../main.dart' show globalScaffoldMessengerKey;

final serviceLocator = GetIt.instance;

/// Called on logout to dispose all user-specific services and reset the locator
/// so the next login starts with a clean slate.
Future<void> teardownDependencies() async {
  if (serviceLocator.isRegistered<NotificationService>()) {
    serviceLocator<NotificationService>().dispose();
    serviceLocator.unregister<NotificationService>();
  }
  if (serviceLocator.isRegistered<PushService>()) {
    serviceLocator.unregister<PushService>();
  }
  if (serviceLocator.isRegistered<ConnectivityService>()) {
    await serviceLocator<ConnectivityService>().dispose();
    serviceLocator.unregister<ConnectivityService>();
  }
  if (serviceLocator.isRegistered<PresenceService>()) {
    serviceLocator<PresenceService>().dispose();
    serviceLocator.unregister<PresenceService>();
  }
  if (serviceLocator.isRegistered<OnlineTransport>()) {
    await serviceLocator<OnlineTransport>().dispose();
    serviceLocator.unregister<OnlineTransport>();
  }
  if (serviceLocator.isRegistered<VoiceService>()) {
    await serviceLocator<VoiceService>().dispose();
    serviceLocator.unregister<VoiceService>();
  }
  if (serviceLocator.isRegistered<BeaconService>()) {
    await serviceLocator<BeaconService>().dispose();
    serviceLocator.unregister<BeaconService>();
  }
  if (serviceLocator.isRegistered<MeshRouter>()) {
    serviceLocator.unregister<MeshRouter>();
  }
  if (serviceLocator.isRegistered<VeilRadioInterface>()) {
    await serviceLocator<VeilRadioInterface>().dispose();
    serviceLocator.unregister<VeilRadioInterface>();
  }
  if (serviceLocator.isRegistered<ExpressionService>()) {
    await serviceLocator<ExpressionService>().dispose();
    serviceLocator.unregister<ExpressionService>();
  }
  if (serviceLocator.isRegistered<ChatBloc>()) {
    serviceLocator.unregister<ChatBloc>();
  }
  // Wipe locally cached friend configs on logout so the next user on this

  // device starts clean. The DB itself persists across logins (it's device-
  // level storage), but its contents are user-specific.
  if (serviceLocator.isRegistered<VeilLocalDatabase>()) {
    await serviceLocator<VeilLocalDatabase>().delete(
      serviceLocator<VeilLocalDatabase>().friendConfigs,
    ).go();
  }
}

/// Called once at auth-time to boot the radio stack.
Future<void> configureDependencies({required String userId, required String username}) async {
  // Auth check using Supabase session or just avoiding duplicate registration
  if (serviceLocator.isRegistered<VeilRadioInterface>()) return;

  final keyManager = serviceLocator<KeyManager>();
  final db = serviceLocator<VeilLocalDatabase>();
  final supabase = Supabase.instance.client;

  // ── 1. Create and Register All Instances FIRST ─────────────────────────────
  final radio = await VeilRadioFactory.create(VeilFrequencies.defaultFrequencies);
  serviceLocator.registerSingleton<VeilRadioInterface>(radio);

  final beacon = BeaconService(
    radio:      radio,
    keyManager: keyManager,
    myUserId:   userId,
  );
  serviceLocator.registerSingleton<BeaconService>(beacon);

  final mesh = MeshRouter(
    radio:      radio,
    keyManager: keyManager,
    db:         db,
    myUserId:   userId,
  );
  serviceLocator.registerSingleton<MeshRouter>(mesh);

  final ns = NotificationService(
    supabase: supabase,
    radio: radio,
    scaffoldMessengerKey: globalScaffoldMessengerKey,
    myUserId: userId,
  );
  if (!serviceLocator.isRegistered<NotificationService>()) {
    serviceLocator.registerSingleton<NotificationService>(ns);
  }

  final push = PushService(
    supabase: supabase,
    myUserId: userId,
  );
  if (!serviceLocator.isRegistered<PushService>()) {
    serviceLocator.registerSingleton<PushService>(push);
  }

  final connectivity = ConnectivityService();
  if (!serviceLocator.isRegistered<ConnectivityService>()) {
    serviceLocator.registerSingleton<ConnectivityService>(connectivity);
  }

  final presence = PresenceService(
    supabase: supabase,
    myUserId: userId,
  );
  if (!serviceLocator.isRegistered<PresenceService>()) {
    serviceLocator.registerSingleton<PresenceService>(presence);
  }

  if (!serviceLocator.isRegistered<OnlineTransport>()) {
    serviceLocator.registerSingleton<OnlineTransport>(OnlineTransport());
  }

  if (!serviceLocator.isRegistered<ExpressionService>()) {
    serviceLocator.registerSingleton<ExpressionService>(ExpressionService());
  }

  if (!serviceLocator.isRegistered<VoiceService>()) {
    serviceLocator.registerSingleton<VoiceService>(VoiceService());
  }

  if (!serviceLocator.isRegistered<ChatBloc>()) {
    serviceLocator.registerFactory<ChatBloc>(() => ChatBloc(
      radio:           serviceLocator<VeilRadioInterface>(),
      beacon:          serviceLocator<BeaconService>(),
      mesh:            serviceLocator<MeshRouter>(),
      connectivity:    serviceLocator<ConnectivityService>(),
      onlineTransport: serviceLocator<OnlineTransport>(),
      pushService:     serviceLocator<PushService>(),
      voice:           serviceLocator<VoiceService>(),
      expression:      serviceLocator<ExpressionService>(),
      keyManager:      serviceLocator<KeyManager>(),
      myUserId:        userId,
      myUsername:      username,
    ));
  }

  // ── 2. Async Initializations (Isolated in try/catch) ───────────────────────
  try {
    await radio.initialize();
    await radio.startScanning();
  } catch (e, st) {
    developer.log('Radio init failed', name: 'ServiceLocator', error: e, stackTrace: st);
  }

  try {
    await mesh.sweepExpiredOutbox();
  } catch (e, st) {
    developer.log('Mesh sweep failed', name: 'ServiceLocator', error: e, stackTrace: st);
  }

  try {
    await ns.initialize();
  } catch (e, st) {
    developer.log('NotificationService init failed', name: 'ServiceLocator', error: e, stackTrace: st);
  }

  try {
    await push.initialize();
  } catch (e, st) {
    developer.log('PushService init failed', name: 'ServiceLocator', error: e, stackTrace: st);
  }

  try {
    await connectivity.initialize();
  } catch (e, st) {
    developer.log('ConnectivityService init failed', name: 'ServiceLocator', error: e, stackTrace: st);
  }

  try {
    await presence.initialize();
  } catch (e, st) {
    developer.log('PresenceService init failed', name: 'ServiceLocator', error: e, stackTrace: st);
  }
}

