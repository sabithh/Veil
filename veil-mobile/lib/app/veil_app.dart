// Veil App Root

import 'dart:async';
import 'dart:developer' as developer;
import 'package:app_links/app_links.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;
import '../features/auth/bloc/auth_bloc.dart';
import '../features/auth/bloc/auth_event.dart';
import '../features/auth/bloc/auth_state.dart';
import '../features/auth/repository/auth_repository.dart';
import '../theme/veil_theme.dart';
import '../core/di/service_locator.dart';
import '../core/services/notification_tap_stream.dart';
import 'router.dart';

import '../main.dart' show globalScaffoldMessengerKey;

class VeilApp extends StatefulWidget {
  const VeilApp({super.key});

  @override
  State<VeilApp> createState() => _VeilAppState();
}

class _VeilAppState extends State<VeilApp> with WidgetsBindingObserver {
  late final AuthBloc _authBloc;
  StreamSubscription<Uri>? _linkSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _authBloc = AuthBloc(repository: serviceLocator<AuthRepository>())
      ..add(const AuthSessionRestored());

    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF0A0A0A),
      systemNavigationBarIconBrightness: Brightness.light,
    ));

    _initDeepLinks();
    _initNotificationTapHandlers();
  }

  void _initNotificationTapHandlers() {
    // App opened from a killed state by tapping a notification.
    FirebaseMessaging.instance.getInitialMessage().then((msg) {
      final friendId = msg?.data['friend_id'] as String?;
      if (friendId != null && friendId.isNotEmpty) {
        emitNotificationTap(friendId);
      }
    });

    // App brought to foreground by tapping a notification.
    FirebaseMessaging.onMessageOpenedApp.listen((msg) {
      final friendId = msg.data['friend_id'] as String?;
      if (friendId != null && friendId.isNotEmpty) {
        emitNotificationTap(friendId);
      }
    });
  }

  void _initDeepLinks() {
    final appLinks = AppLinks();

    // Handle link that launched the app from a cold start
    appLinks.getInitialLink().then((uri) {
      if (uri != null) _handleDeepLink(uri);
    }).catchError((e) {
      developer.log('Deep link initial error', name: 'VeilApp', error: e);
    });

    // Handle links while the app is already running
    _linkSub = appLinks.uriLinkStream.listen(
      _handleDeepLink,
      onError: (e) =>
          developer.log('Deep link stream error', name: 'VeilApp', error: e),
    );
  }

  Future<void> _handleDeepLink(Uri uri) async {
    developer.log('Deep link received: $uri', name: 'VeilApp');
    if (uri.scheme != 'veil') return;

    try {
      // Exchange the PKCE code (or implicit token) for a session.
      await Supabase.instance.client.auth.getSessionFromUrl(uri);

      // Detect password-reset links — both PKCE (?type=recovery) and implicit
      // flow (#type=recovery) are checked.
      final fragmentParams = uri.fragment.isNotEmpty
          ? Uri.splitQueryString(uri.fragment)
          : const <String, String>{};
      final linkType =
          uri.queryParameters['type'] ?? fragmentParams['type'];

      if (linkType == 'recovery') {
        _authBloc.add(const AuthRecoveryLinkOpened());
      } else {
        _authBloc.add(const AuthCheckRequested());
      }
    } catch (e) {
      developer.log('Deep link auth error', name: 'VeilApp', error: e);
      globalScaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text(
              'Confirmation failed: ${e.toString().replaceFirst('AuthException: ', '')}'),
          backgroundColor: const Color(0xFFFF3B3B),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  void dispose() {
    _linkSub?.cancel();
    _authBloc.close();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshSessionSilently();
    }
  }

  Future<void> _refreshSessionSilently() async {
    if (!serviceLocator.isRegistered<AuthRepository>()) return;
    try {
      await serviceLocator<AuthRepository>().refreshSessionIfPossible();
    } catch (e, st) {
      developer.log(
        'Silent session refresh failed',
        name: 'VeilApp',
        error: e,
        stackTrace: st,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _authBloc,
      child: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) async {
          if (state is AuthAuthenticated) {
            await configureDependencies(userId: state.userId, username: state.username);
          } else if (state is AuthUnauthenticated) {
            await teardownDependencies();
          }
        },
        child: MaterialApp(
          title: 'Veil',
          debugShowCheckedModeBanner: false,
          theme: VeilTheme.dark,
          scaffoldMessengerKey: globalScaffoldMessengerKey,
          home: const VeilRouter(),
        ),
      ),
    );
  }
}
