// Veil App Root

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../features/auth/bloc/auth_bloc.dart';
import '../features/auth/bloc/auth_event.dart';
import '../features/auth/bloc/auth_state.dart';
import '../features/auth/repository/auth_repository.dart';
import '../theme/veil_theme.dart';
import '../core/di/service_locator.dart';
import 'router.dart';

import '../main.dart' show globalScaffoldMessengerKey;

class VeilApp extends StatefulWidget {
  const VeilApp({super.key});

  @override
  State<VeilApp> createState() => _VeilAppState();
}

class _VeilAppState extends State<VeilApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Lock to portrait
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    // Dark status bar
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor:            Colors.transparent,
      statusBarIconBrightness:   Brightness.light,
      systemNavigationBarColor:  Color(0xFF0A0A0A),
      systemNavigationBarIconBrightness: Brightness.light,
    ));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // App came back to foreground — refresh the Supabase token if it's
      // close to expiring. Errors are handled inside the repository.
      _refreshSessionSilently();
    }
  }

  Future<void> _refreshSessionSilently() async {
    if (!serviceLocator.isRegistered<AuthRepository>()) return;
    try {
      await serviceLocator<AuthRepository>().refreshSessionIfPossible();
    } catch (_) {
      // AuthException will eventually propagate via the next API call's
      // 401, which the BLoC handles by signing out.
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => AuthBloc(
        repository: serviceLocator<AuthRepository>(),
      )..add(const AuthSessionRestored()),
      child: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) async {
          if (state is AuthAuthenticated) {
            // Boot radio stack for this user (initialize() is called inside)
            await configureDependencies(userId: state.userId);
          } else if (state is AuthUnauthenticated) {
            // Tear down all user-specific services so the next login starts clean.
            await teardownDependencies();
          }
        },
        child: MaterialApp(
          title:        'Veil',
          debugShowCheckedModeBanner: false,
          theme:        VeilTheme.dark,
          scaffoldMessengerKey: globalScaffoldMessengerKey,
          home:         const VeilRouter(),
        ),
      ),
    );
  }
}
