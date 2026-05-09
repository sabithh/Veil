// Veil Service Locator (GetIt)
// Boots the radio stack after authentication.

import 'package:get_it/get_it.dart';
import '../../features/radio/services/radio_manager.dart';
import '../../features/radio/services/beacon_service.dart';
import '../../features/radio/services/mesh_router.dart';
import '../../features/chat/bloc/chat_bloc.dart';
import '../../features/chat/services/online_transport.dart';
import '../crypto/key_manager.dart';
import '../constants/frequencies.dart';

import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/notification_service.dart';
import '../services/connectivity_service.dart';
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
  if (serviceLocator.isRegistered<OnlineTransport>()) {
    serviceLocator.unregister<OnlineTransport>();
  }
  if (serviceLocator.isRegistered<BeaconService>()) {
    serviceLocator.unregister<BeaconService>();
  }
  if (serviceLocator.isRegistered<MeshRouter>()) {
    serviceLocator.unregister<MeshRouter>();
  }
  if (serviceLocator.isRegistered<VeilRadioInterface>()) {
    serviceLocator.unregister<VeilRadioInterface>();
  }
  if (serviceLocator.isRegistered<ChatBloc>()) {
    serviceLocator.unregister<ChatBloc>();
  }
}

/// Called once at auth-time to boot the radio stack.
Future<void> configureDependencies({required String userId}) async {
  // Auth check using Supabase session or just avoiding duplicate registration
  if (serviceLocator.isRegistered<VeilRadioInterface>()) return;

  // ── Radio ─────────────────────────────────────────────────────────────────
  final radio = await VeilRadioFactory.create(VeilFrequencies.defaultFrequencies);
  await radio.initialize();
  await radio.startScanning();
  serviceLocator.registerSingleton<VeilRadioInterface>(radio);

  // ── Services ──────────────────────────────────────────────────────────────
  final keyManager = serviceLocator<KeyManager>();

  final beacon = BeaconService(
    radio:      radio,
    keyManager: keyManager,
    myUserId:   userId,
  );
  serviceLocator.registerSingleton<BeaconService>(beacon);

  final mesh = MeshRouter(
    radio:      radio,
    keyManager: keyManager,
    myUserId:   userId,
  );
  serviceLocator.registerSingleton<MeshRouter>(mesh);

  // ── Notifications ─────────────────────────────────────────────────────────
  if (!serviceLocator.isRegistered<NotificationService>()) {
    final ns = NotificationService(
      supabase: Supabase.instance.client,
      radio: radio,
      scaffoldMessengerKey: globalScaffoldMessengerKey,
      myUserId: userId,
    );
    await ns.initialize(); // start radio listener + DM channel subscriptions
    serviceLocator.registerSingleton<NotificationService>(ns);
  }

  // ── Push notifications (killed-state FCM delivery) ───────────────────────
  if (!serviceLocator.isRegistered<PushService>()) {
    final push = PushService(
      supabase: Supabase.instance.client,
      myUserId: userId,
    );
    await push.initialize();
    serviceLocator.registerSingleton<PushService>(push);
  }

  // ── Connectivity (drives offline/online mode switch) ──────────────────────
  if (!serviceLocator.isRegistered<ConnectivityService>()) {
    final connectivity = ConnectivityService();
    await connectivity.initialize();
    serviceLocator.registerSingleton<ConnectivityService>(connectivity);
  }

  // ── Online Transport (Supabase Realtime broadcast, ephemeral) ─────────────
  if (!serviceLocator.isRegistered<OnlineTransport>()) {
    serviceLocator.registerSingleton<OnlineTransport>(OnlineTransport());
  }

  // ── Chat BLoC Factory ─────────────────────────────────────────────────────
  serviceLocator.registerFactory<ChatBloc>(() => ChatBloc(
    radio:           serviceLocator<VeilRadioInterface>(),
    beacon:          serviceLocator<BeaconService>(),
    mesh:            serviceLocator<MeshRouter>(),
    keyManager:      serviceLocator<KeyManager>(),
    connectivity:    serviceLocator<ConnectivityService>(),
    onlineTransport: serviceLocator<OnlineTransport>(),
    pushService:     serviceLocator<PushService>(),
    myUserId:        userId,
  ));
}
