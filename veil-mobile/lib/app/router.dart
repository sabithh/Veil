// Veil App Router — navigation shell

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cryptography/cryptography.dart';
import '../features/auth/bloc/auth_bloc.dart';
import '../features/auth/bloc/auth_state.dart';
import '../features/auth/screens/splash_screen.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/register_screen.dart';
import '../features/auth/screens/email_confirmation_screen.dart';
import '../features/friends/bloc/friends_bloc.dart';
import '../features/friends/screens/friends_list_screen.dart';
import '../features/friends/screens/add_friend_screen.dart';
import '../features/friends/repository/friends_repository.dart';
import '../features/pairing/screens/pairing_screen.dart';
import '../features/pairing/screens/pairing_success_screen.dart';
import '../features/pairing/screens/sas_verify_screen.dart';
import '../features/pairing/models/friend_config.dart';
import '../features/pairing/models/qr_payload.dart';
import '../features/pairing/services/key_exchange_service.dart';
import '../core/crypto/encryptor.dart';
import '../core/constants/frequencies.dart';
import '../features/auth/repository/auth_repository.dart';
import '../features/chat/screens/chat_screen.dart';
import '../features/chat/bloc/chat_bloc.dart';
import '../main.dart' show globalScaffoldMessengerKey;
import '../features/settings/screens/settings_screen.dart';
import '../features/settings/screens/profile_screen.dart';
import '../core/di/service_locator.dart';
import '../theme/colors.dart';

class VeilRouter extends StatefulWidget {
  const VeilRouter({super.key});

  @override
  State<VeilRouter> createState() => _VeilRouterState();
}

class _VeilRouterState extends State<VeilRouter> {
  bool _splashDone   = false;
  bool _showRegister = false;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        // ── Splash ────────────────────────────────────────────────────────
        if (!_splashDone) {
          return SplashScreen(
            onComplete: () => setState(() => _splashDone = true),
          );
        }

        // Auth check still in progress — hold on a blank screen so the login
        // page never flashes before we know the user is already signed in.
        if (authState is AuthInitial || authState is AuthLoading) {
          return const Scaffold(backgroundColor: VeilColors.background);
        }

        // ── Email confirmation pending ─────────────────────────────────────
        if (authState is AuthEmailConfirmationPending) {
          return EmailConfirmationScreen(
            email: authState.email,
            onBackToLogin: () => setState(() => _showRegister = false),
          );
        }

        // ── Auth ──────────────────────────────────────────────────────────
        if (authState is! AuthAuthenticated) {
          return _showRegister
              ? RegisterScreen(
                  onLoginTap: () => setState(() => _showRegister = false),
                )
              : LoginScreen(
                  onRegisterTap: () => setState(() => _showRegister = true),
                );
        }

        // ── Authenticated ─────────────────────────────────────────────────
        return _AuthenticatedShell(userId: authState.userId);
      },
    );
  }
}

// ─── Authenticated Navigation Shell ──────────────────────────────────────────

class _AuthenticatedShell extends StatefulWidget {
  final String userId;
  const _AuthenticatedShell({required this.userId});

  @override
  State<_AuthenticatedShell> createState() => _AuthenticatedShellState();
}

enum _Route {
  friends,
  addFriend,
  pairing,
  sasVerify,
  pairingSuccess,
  chat,
  settings,
  profile,
}

class _AuthenticatedShellState extends State<_AuthenticatedShell> {
  _Route _currentRoute = _Route.friends;
  FriendConfig? _pairingFriend;
  FriendConfig? _chatFriend;
  PairingStep _pairingStep      = PairingStep.generatingKeys;
  String?     _pairingUsername;
  String?     _pendingSas;
  FriendConfig? _pendingFriendConfig;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => FriendsBloc(repo: serviceLocator<FriendsRepository>()),
      child: Navigator(
        pages: _buildPages(),
        onDidRemovePage: (page) {
          // Pop handling
          setState(() {
            if (_currentRoute == _Route.chat) {
              _currentRoute = _Route.friends;
            } else if (_currentRoute == _Route.settings) {
              _currentRoute = _Route.friends;
            } else if (_currentRoute == _Route.profile) {
              _currentRoute = _Route.settings;
            } else if (_currentRoute == _Route.addFriend) {
              _currentRoute = _Route.friends;
            } else if (_currentRoute == _Route.pairing) {
              _currentRoute = _Route.addFriend;
            } else if (_currentRoute == _Route.sasVerify) {
              _pendingFriendConfig = null;
              _pendingSas = null;
              _currentRoute = _Route.addFriend;
            }
          });
        },
      ),
    );
  }

  List<Page<dynamic>> _buildPages() {
    final pages = <Page<dynamic>>[];

    // ── Friends (root) ────────────────────────────────────────────────────
    pages.add(MaterialPage(
      key: const ValueKey('friends'),
      child: FriendsListScreen(
        onFriendTap: (friend) async {
          final config = await _buildAutoChatConfig(friend);
          _openChat(config);
        },
        onAddFriend:    () => setState(() => _currentRoute = _Route.addFriend),
        onSettingsTap:  () => setState(() => _currentRoute = _Route.settings),
      ),
    ));

    if (_currentRoute == _Route.addFriend ||
        _currentRoute == _Route.pairing ||
        _currentRoute == _Route.sasVerify ||
        _currentRoute == _Route.pairingSuccess) {
      pages.add(MaterialPage(
        key: const ValueKey('addFriend'),
        child: AddFriendScreen(
          onQrScan: (QrPayload payload) => _startQrPairing(payload),
        ),
      ));
    }

    if (_currentRoute == _Route.pairing ||
        _currentRoute == _Route.sasVerify ||
        _currentRoute == _Route.pairingSuccess) {
      pages.add(MaterialPage(
        key: const ValueKey('pairing'),
        child: PairingScreen(
          friendUsername: _pairingUsername ?? '',
          currentStep:    _pairingStep,
        ),
      ));
    }

    if (_currentRoute == _Route.sasVerify &&
        _pendingSas != null &&
        _pendingFriendConfig != null) {
      pages.add(MaterialPage(
        key: const ValueKey('sasVerify'),
        child: SasVerifyScreen(
          friendUsername: _pendingFriendConfig!.friendUsername,
          sas:            _pendingSas!,
          onConfirm:      _onSasConfirmed,
          onReject:       _onSasRejected,
        ),
      ));
    }

    if (_currentRoute == _Route.pairingSuccess && _pairingFriend != null) {
      pages.add(MaterialPage(
        key: const ValueKey('pairingSuccess'),
        child: PairingSuccessScreen(
          friendUsername:   _pairingFriend!.friendUsername,
          primaryFrequency: _pairingFriend!.primaryFrequency,
          onOpenChat:       () => _openChat(_pairingFriend!),
        ),
      ));
    }

    if (_currentRoute == _Route.chat && _chatFriend != null) {
      pages.add(MaterialPage(
        key: const ValueKey('chat'),
        child: BlocProvider(
          create: (_) => serviceLocator<ChatBloc>(),
          child: ChatScreen(friend: _chatFriend!),
        ),
      ));
    }

    if (_currentRoute == _Route.settings || _currentRoute == _Route.profile) {
      pages.add(MaterialPage(
        key: const ValueKey('settings'),
        child: SettingsScreen(
          onProfileTap: () => setState(() => _currentRoute = _Route.profile),
          onBack: () => setState(() => _currentRoute = _Route.friends),
        ),
      ));
    }
    
    if (_currentRoute == _Route.profile) {
      pages.add(MaterialPage(
        key: const ValueKey('profile'),
        child: ProfileScreen(
          onBack: () => setState(() => _currentRoute = _Route.settings),
        ),
      ));
    }

    return pages;
  }

  void _startQrPairing(QrPayload payload) {
    setState(() {
      _pairingUsername = payload.username;
      _pairingStep     = PairingStep.generatingKeys;
      _currentRoute    = _Route.pairing;
    });
    _runQrPairingFlow(payload);
  }

  Future<void> _runQrPairingFlow(QrPayload payload) async {
    try {
      // Reject QR codes older than 5 minutes — prevents replay of stale codes.
      final age = DateTime.now().millisecondsSinceEpoch - payload.timestamp;
      if (age > const Duration(minutes: 5).inMilliseconds) {
        throw Exception('QR code has expired. Ask your friend to generate a new one.');
      }

      final keyExchangeService = serviceLocator<KeyExchangeService>();
      final authRepo = serviceLocator<AuthRepository>();
      final session = await authRepo.getStoredSession();
      if (session == null) throw Exception('Not authenticated');

      await Future.delayed(const Duration(milliseconds: 600));
      setState(() => _pairingStep = PairingStep.performingExchange);

      final config = await keyExchangeService.pairViaQr(
        myUserId: session.userId,
        myUsername: session.username,
        scannedPayload: payload,
      );

      await Future.delayed(const Duration(milliseconds: 600));
      setState(() => _pairingStep = PairingStep.negotiatingFrequencies);

      // Compute SAS from the freshly-derived shared key. Both peers do this
      // independently from the same key — if they match, no MitM happened.
      final sas = await KeyExchangeService.computeSas(
        VeilEncryptor.keyFromBase64(config.sharedEncryptionKey),
      );

      // Pause the flow at "performing exchange" → SAS verification.
      // The user must visually confirm the same code shows on both phones
      // before we save the FriendConfig to local DB.
      setState(() {
        _pendingFriendConfig = config;
        _pendingSas          = sas;
        _currentRoute        = _Route.sasVerify;
      });
    } catch (e) {
      debugPrint('QR Pairing error: $e');
      globalScaffoldMessengerKey.currentState?.showSnackBar(SnackBar(
        content: Text(e.toString().replaceFirst('Exception: ', '')),
        backgroundColor: const Color(0xFFE74C3C),
        behavior: SnackBarBehavior.floating,
      ));
      setState(() => _currentRoute = _Route.addFriend);
    }
  }

  Future<void> _onSasConfirmed() async {
    final config = _pendingFriendConfig;
    if (config == null) return;

    setState(() => _pairingStep = PairingStep.savingToDevice);
    await Future.delayed(const Duration(milliseconds: 400));
    setState(() => _pairingStep = PairingStep.established);
    await Future.delayed(const Duration(milliseconds: 800));

    // Derive the same SHA-256 key that _buildAutoChatConfig uses, so the
    // freshly-paired friend and a re-opened chat share identical encryption keys.
    final sharedKey = await _deriveSharedEncryptionKey(widget.userId, config.friendId);
    final consistentConfig = FriendConfig(
      id: config.id,
      friendId: config.friendId,
      friendUsername: config.friendUsername,
      friendPublicKey: config.friendPublicKey,
      sharedEncryptionKey: sharedKey,
      primaryFrequency: config.primaryFrequency,
      backupFrequencies: config.backupFrequencies,
      beaconPattern: config.beaconPattern,
      beaconIntervalSeconds: config.beaconIntervalSeconds,
      protocolVersion: config.protocolVersion,
      pairedAt: config.pairedAt,
    );

    setState(() {
      _pairingFriend       = consistentConfig;
      _pendingFriendConfig = null;
      _pendingSas          = null;
      _currentRoute        = _Route.pairingSuccess;
    });
  }

  void _onSasRejected() {
    // User says the codes didn't match → abort. The shared key derived from
    // the (potentially tampered) ECDH is discarded; the user must rescan.
    setState(() {
      _pendingFriendConfig = null;
      _pendingSas          = null;
      _pairingFriend       = null;
      _currentRoute        = _Route.addFriend;
    });
    final messenger = globalScaffoldMessengerKey.currentState;
    messenger?.showSnackBar(const SnackBar(
      content: Text("Pairing aborted — codes didn't match. Try scanning again."),
      backgroundColor: Color(0xFFE74C3C),
      behavior: SnackBarBehavior.floating,
    ));
  }

  void _openChat(FriendConfig friend) {
    setState(() {
      _chatFriend   = friend;
      _currentRoute = _Route.chat;
    });
  }

  Future<FriendConfig> _buildAutoChatConfig(FriendListItem friend) async {
    final sharedKey = await _deriveSharedEncryptionKey(widget.userId, friend.friendId);

    // Derive the beacon pattern the same way KeyExchangeService does at pairing time,
    // so radio beacons are recognised even when the original FriendConfig is rebuilt.
    final sortedIds = [widget.userId, friend.friendId]..sort();
    final beaconPattern = base64Encode(
      utf8.encode(sortedIds.join('|')),
    ).substring(0, 16);

    return FriendConfig(
      id: friend.pairId,
      friendId: friend.friendId,
      friendUsername: friend.friendUsername,
      friendPublicKey: friend.friendPublicKey,
      sharedEncryptionKey: sharedKey,
      primaryFrequency: VeilFrequencies.defaultFrequencies.first,
      backupFrequencies: VeilFrequencies.defaultFrequencies.skip(1).toList(),
      beaconPattern: beaconPattern,
      beaconIntervalSeconds: 30,
      protocolVersion: 1,
      pairedAt: friend.pairedAt,
    );
  }

  Future<String> _deriveSharedEncryptionKey(String userA, String userB) async {
    final pair = [userA, userB]..sort();
    final digest = await Sha256().hash(utf8.encode('${pair[0]}:${pair[1]}'));
    return base64Encode(digest.bytes);
  }
}
