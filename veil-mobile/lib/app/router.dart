// Veil App Router — navigation shell

import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cryptography/cryptography.dart';
import '../features/auth/bloc/auth_bloc.dart';
import '../features/auth/bloc/auth_event.dart';
import '../features/auth/bloc/auth_state.dart';
import '../features/auth/screens/splash_screen.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/register_screen.dart';
import '../features/auth/screens/otp_screen.dart';
import '../features/auth/screens/new_password_screen.dart';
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
import '../core/di/service_locator.dart';
import '../core/storage/local_db.dart';
import '../core/services/notification_tap_stream.dart';
import '../theme/colors.dart';
import 'package:drift/drift.dart' show Value;
import '../core/storage/secure_storage.dart';
import '../features/here/bloc/here_bloc.dart';
import '../features/here/bloc/here_event.dart';
import '../features/here/bloc/here_state.dart';
import '../features/here/bloc/here_editor_bloc.dart';
import '../features/here/screens/here_feed_screen.dart';
import '../features/here/screens/here_camera_screen.dart';
import '../features/here/screens/here_editor_screen.dart';
import '../features/here/screens/here_publish_screen.dart';
import '../features/here/screens/here_profile_screen.dart';
import '../features/here/screens/here_post_detail_screen.dart';
import '../features/here/models/here_post.dart';
import '../features/here/repository/here_repository.dart';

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

        // ── OTP pending (signup or recovery) ──────────────────────────────
        if (authState is AuthOtpPending) {
          return OtpScreen(
            email: authState.email,
            otpType: authState.otpType,
            onBackToLogin: () {
              setState(() => _showRegister = false);
              context.read<AuthBloc>().add(const AuthCheckRequested());
            },
          );
        }

        // ── Recovery OTP verified — user must set a new password ────────────
        if (authState is AuthPasswordUpdateRequired) {
          return const NewPasswordScreen();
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
  // HERE routes
  hereFeed,
  hereCamera,
  hereEditor,
  herePublish,
  hereProfile,
  herePostDetail,
  hereUserProfile,
}

/// Bottom navigation tab index.
enum _BottomTab { friends, here, hereProfile }

class _AuthenticatedShellState extends State<_AuthenticatedShell> {
  _Route _currentRoute = _Route.friends;
  _BottomTab _currentTab = _BottomTab.friends;
  FriendConfig? _pairingFriend;
  FriendConfig? _chatFriend;
  PairingStep _pairingStep      = PairingStep.generatingKeys;
  String?     _pairingUsername;
  String?     _pendingSas;
  FriendConfig? _pendingFriendConfig;
  StreamSubscription<String>? _notifTapSub;
  late final FriendsBloc _friendsBloc;
  late final HereBloc _hereBloc;

  // HERE navigation state
  Uint8List? _capturedPhotoBytes;
  List<int>? _editedPhotoBytes;
  HerePost? _selectedHerePost;
  String? _viewingUserId;
  String? _viewingUsername;
  int _hereTodayCount = 0;
  int _hereMaxDaily = 5;

  @override
  void initState() {
    super.initState();
    _friendsBloc = FriendsBloc(
      repo: serviceLocator<FriendsRepository>(),
      db: serviceLocator<VeilLocalDatabase>(),
    );
    _hereBloc = HereBloc(repo: serviceLocator<HereRepository>());
    _notifTapSub = notificationTapStream.listen(_navigateToFriendChat);
  }

  @override
  void dispose() {
    _notifTapSub?.cancel();
    _friendsBloc.close();
    _hereBloc.close();
    super.dispose();
  }

  Future<void> _navigateToFriendChat(String friendId) async {
    try {
      final repo = serviceLocator<FriendsRepository>();
      final friends = await repo.listFriends();
      final match = friends.where((f) => f.friendId == friendId).firstOrNull;
      if (match == null || !mounted) return;
      final config = await _buildAutoChatConfig(match);
      _openChat(config);
    } catch (e) {
      developer.log('Notification tap nav failed', name: 'Router', error: e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _friendsBloc),
        BlocProvider.value(value: _hereBloc),
      ],
      child: PopScope(
        canPop: _currentRoute == _Route.friends ||
                _currentRoute == _Route.hereFeed ||
                _currentRoute == _Route.hereProfile,
        onPopInvokedWithResult: (didPop, dynamic result) {
          if (didPop) return;
          _handleBackNavigation();
        },
        child: Scaffold(
          backgroundColor: VeilColors.background,
          body: Navigator(
            pages: _buildPages(),
            onDidRemovePage: (page) {
              _handleBackNavigation();
            },
          ),
          bottomNavigationBar: _buildBottomNav(),
        ),
      ),
    );
  }

  void _handleBackNavigation() {
    final leaving = _currentRoute;
    setState(() {
      switch (_currentRoute) {
        case _Route.chat:
          _currentRoute = _Route.friends;
          break;
        case _Route.settings:
          _currentRoute = _Route.friends;
          break;
        case _Route.addFriend:
          _currentRoute = _Route.friends;
          break;
        case _Route.pairing:
          _currentRoute = _Route.addFriend;
          break;
        case _Route.sasVerify:
          _pendingFriendConfig = null;
          _pendingSas = null;
          _currentRoute = _Route.addFriend;
          break;
        case _Route.pairingSuccess:
          _pairingFriend = null;
          _currentRoute = _Route.friends;
          break;
        // HERE routes
        case _Route.hereCamera:
          _currentRoute = _Route.hereFeed;
          _capturedPhotoBytes = null;
          break;
        case _Route.hereEditor:
          _currentRoute = _Route.hereCamera;
          _editedPhotoBytes = null;
          break;
        case _Route.herePublish:
          _currentRoute = _Route.hereEditor;
          break;
        case _Route.herePostDetail:
          _selectedHerePost = null;
          _currentRoute = _Route.hereFeed;
          break;
        case _Route.hereUserProfile:
          _viewingUserId = null;
          _viewingUsername = null;
          _currentRoute = _Route.hereFeed;
          break;
        default:
          break;
      }
    });
    if (leaving == _Route.addFriend) _reloadFriends();
  }

  Widget? _buildBottomNav() {
    // Only show the bottom nav bar on the three root tabs.
    // Every sub-screen (chat, settings, camera, editor, publish,
    // post detail, user profile) should have no bottom bar.
    const _rootRoutes = {
      _Route.friends,
      _Route.hereFeed,
      _Route.hereProfile,
    };
    if (!_rootRoutes.contains(_currentRoute)) {
      return null;
    }


    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 8, 28, 12),
        child: Container(
          height: 58,
          decoration: BoxDecoration(
            color: VeilColors.surfaceElevated,
            borderRadius: BorderRadius.circular(29),
            border: Border.all(color: VeilColors.surfaceBorder, width: 0.8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              _navItem(Icons.people_alt_outlined, Icons.people_alt, 'VEIL', _BottomTab.friends),
              _navItem(Icons.camera_alt_outlined, Icons.camera_alt, 'HERE', _BottomTab.here),
              _navItem(Icons.grid_on_outlined, Icons.grid_on, 'PROFILE', _BottomTab.hereProfile),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(IconData icon, IconData activeIcon, String label, _BottomTab tab) {
    final isActive = _currentTab == tab;
    return Expanded(
      child: GestureDetector(
        onTap: () => _switchTab(tab),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: isActive ? VeilColors.purple.withValues(alpha: 0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: Icon(
                  isActive ? activeIcon : icon,
                  key: ValueKey(isActive),
                  color: isActive ? VeilColors.purpleLight : VeilColors.textMuted,
                  size: 20,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  color: isActive ? VeilColors.purpleLight : VeilColors.textMuted,
                  fontSize: 10,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.normal,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _switchTab(_BottomTab tab) {
    setState(() {
      _currentTab = tab;
      switch (tab) {
        case _BottomTab.friends:
          _currentRoute = _Route.friends;
          break;
        case _BottomTab.here:
          _currentRoute = _Route.hereFeed;
          break;
        case _BottomTab.hereProfile:
          _currentRoute = _Route.hereProfile;
          break;
      }
    });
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

    if (_currentRoute == _Route.settings) {
      pages.add(MaterialPage(
        key: const ValueKey('settings'),
        child: SettingsScreen(
          onBack: () => setState(() => _currentRoute = _Route.friends),
        ),
      ));
    }

    // ── HERE Routes ──────────────────────────────────────────────────────────

    if (_currentRoute == _Route.hereFeed ||
        _currentRoute == _Route.hereCamera ||
        _currentRoute == _Route.hereEditor ||
        _currentRoute == _Route.herePublish ||
        _currentRoute == _Route.herePostDetail ||
        _currentRoute == _Route.hereUserProfile) {
      pages.add(MaterialPage(
        key: const ValueKey('hereFeed'),
        child: HereFeedScreen(
          onCameraTap: () => _openHereCamera(),
          onUsernameTap: (userId, username) {
            setState(() {
              _viewingUserId = userId;
              _viewingUsername = username;
              _currentRoute = _Route.hereUserProfile;
            });
          },
          onPostTap: (postId) {
            // Find the post from the bloc state
            final state = _hereBloc.state;
            if (state is HereFeedLoaded) {
              final post = state.posts.where((p) => p.id == postId).firstOrNull;
              if (post != null) {
                setState(() {
                  _selectedHerePost = post;
                  _currentRoute = _Route.herePostDetail;
                });
              }
            }
          },
        ),
      ));
    }

    if (_currentRoute == _Route.hereCamera ||
        _currentRoute == _Route.hereEditor ||
        _currentRoute == _Route.herePublish) {
      pages.add(MaterialPage(
        key: const ValueKey('hereCamera'),
        child: HereCameraScreen(
          todayPostCount: _hereTodayCount,
          maxDailyPosts: _hereMaxDaily,
          onPhotoCaptured: (bytes) {
            setState(() {
              _capturedPhotoBytes = bytes;
              _currentRoute = _Route.hereEditor;
            });
          },
          onBack: () => setState(() => _currentRoute = _Route.hereFeed),
        ),
      ));
    }

    if ((_currentRoute == _Route.hereEditor ||
         _currentRoute == _Route.herePublish) &&
        _capturedPhotoBytes != null) {
      pages.add(MaterialPage(
        key: const ValueKey('hereEditor'),
        child: BlocProvider(
          create: (_) => HereEditorBloc(),
          child: HereEditorScreen(
            photoBytes: _capturedPhotoBytes!,
            onNext: (editedBytes) {
              setState(() {
                _editedPhotoBytes = editedBytes;
                _currentRoute = _Route.herePublish;
              });
            },
            onBack: () => setState(() {
              _currentRoute = _Route.hereCamera;
              _capturedPhotoBytes = null;
            }),
          ),
        ),
      ));
    }

    if (_currentRoute == _Route.herePublish && _editedPhotoBytes != null) {
      pages.add(MaterialPage(
        key: const ValueKey('herePublish'),
        child: HerePublishScreen(
          editedPhotoBytes: _editedPhotoBytes!,
          onPublished: () {
            setState(() {
              _capturedPhotoBytes = null;
              _editedPhotoBytes = null;
              _currentRoute = _Route.hereFeed;
            });
            _hereBloc.add(const HereFeedLoadRequested());
          },
          onBack: () => setState(() => _currentRoute = _Route.hereEditor),
        ),
      ));
    }

    if (_currentRoute == _Route.herePostDetail && _selectedHerePost != null) {
      pages.add(MaterialPage(
        key: const ValueKey('herePostDetail'),
        child: HerePostDetailScreen(
          post: _selectedHerePost!,
          isOwnPost: _selectedHerePost!.userId == widget.userId,
          onBack: () => setState(() {
            _selectedHerePost = null;
            _currentRoute = _Route.hereFeed;
          }),
          onDeleted: () => setState(() {
            _selectedHerePost = null;
            _currentRoute = _Route.hereFeed;
          }),
        ),
      ));
    }

    if (_currentRoute == _Route.hereUserProfile && _viewingUserId != null) {
      pages.add(MaterialPage(
        key: ValueKey('hereUserProfile_$_viewingUserId'),
        child: HereProfileScreen(
          userId: _viewingUserId,
          username: _viewingUsername,
          onPostTap: (post) {
            setState(() {
              _selectedHerePost = post;
              _currentRoute = _Route.herePostDetail;
            });
          },
          onBack: () => setState(() {
            _viewingUserId = null;
            _viewingUsername = null;
            _currentRoute = _Route.hereFeed;
          }),
        ),
      ));
    }

    // ── HERE Profile Tab ────────────────────────────────────────────────────

    if (_currentRoute == _Route.hereProfile) {
      pages.add(MaterialPage(
        key: const ValueKey('hereProfile'),
        child: HereProfileScreen(
          onCameraTap: () => _openHereCamera(),
          onSettingsTap: () => setState(() => _currentRoute = _Route.settings),
          onPostTap: (post) {
            setState(() {
              _selectedHerePost = post;
              _currentRoute = _Route.herePostDetail;
            });
          },
        ),
      ));
    }

    return pages;
  }

  Future<void> _openHereCamera() async {
    // Fetch today's count before opening camera
    try {
      final repo = serviceLocator<HereRepository>();
      final count = await repo.getTodayPostCount();
      _hereTodayCount = count;
      _hereMaxDaily = repo.maxDailyPosts;
    } catch (_) {}
    setState(() => _currentRoute = _Route.hereCamera);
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

      await Future.delayed(const Duration(milliseconds: 10));
      setState(() => _pairingStep = PairingStep.performingExchange);

      final config = await keyExchangeService.pairViaQr(
        myUserId: session.userId,
        myUsername: session.username,
        scannedPayload: payload,
      );

      await Future.delayed(const Duration(milliseconds: 10));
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
      developer.log('QR Pairing error: $e', name: 'Router');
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

    // Persist the SAS-verified QR ephemeral ECDH key to local DB so future
    // chat opens load it rather than falling back to a weaker derivation.
    try {
      await serviceLocator<VeilLocalDatabase>().upsertFriend(
        FriendConfigsCompanion.insert(
          id: config.id,
          friendId: config.friendId,
          friendUsername: config.friendUsername,
          friendPublicKey: config.friendPublicKey,
          primaryFrequency: config.primaryFrequency,
          backupFrequencies: jsonEncode(config.backupFrequencies),
          beaconPattern: config.beaconPattern,
          beaconIntervalSeconds: Value(config.beaconIntervalSeconds),
          protocolVersion: Value(config.protocolVersion),
          pairedAt: config.pairedAt,
        ),
      );
      
      // Store the symmetric encryption key securely
      await serviceLocator<VeilSecureStorage>().write(
        'shared_key_${config.friendId}', 
        config.sharedEncryptionKey,
      );
    } catch (e, st) {
      developer.log('Failed to save pairing config to local DB',
          name: 'Router', error: e, stackTrace: st);
    }

    setState(() => _pairingStep = PairingStep.established);
    await Future.delayed(const Duration(milliseconds: 800));

    setState(() {
      _pairingFriend       = config;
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

  void _reloadFriends() {
    _friendsBloc.add(const FriendsLoadRequested());
  }

  void _openChat(FriendConfig friend) {
    setState(() {
      _chatFriend   = friend;
      _currentRoute = _Route.chat;
    });
  }

  Future<FriendConfig> _buildAutoChatConfig(FriendListItem friend) async {
    // 1. Local DB — QR-verified ECDH key (strongest; only present after QR pairing on this device)
    final db = serviceLocator<VeilLocalDatabase>();
    final stored = await db.getFriend(friend.friendId);
    if (stored != null) {
      final backups = (jsonDecode(stored.backupFrequencies) as List)
          .map((e) => (e as num).toDouble())
          .toList();
      return FriendConfig(
        id: stored.id,
        friendId: stored.friendId,
        friendUsername: friend.friendUsername, // use fresh name in case it changed
        friendPublicKey: stored.friendPublicKey,
        sharedEncryptionKey: (await serviceLocator<VeilSecureStorage>().read('shared_key_${friend.friendId}')) ?? '',
        primaryFrequency: stored.primaryFrequency,
        backupFrequencies: backups,
        beaconPattern: stored.beaconPattern,
        beaconIntervalSeconds: stored.beaconIntervalSeconds,
        protocolVersion: stored.protocolVersion,
        pairedAt: stored.pairedAt,
      );
    }

    // 2. Deterministic SHA-256 key derived from sorted user-ID pair.
    //    Both peers independently compute the same value — always symmetric.
    //    The X25519 ECDH path was removed: it requires both users to have
    //    uploaded their x25519_public_key before either opens chat, and any
    //    timing asymmetry (e.g. stored session vs. fresh login) silently
    //    produces different keys, causing decryption to fail for all messages.
    //    QR-paired friends (path 1, LocalDB) are unaffected — their key was
    //    exchanged explicitly during pairing and is always in sync.
    final sharedKey = await _deriveSharedEncryptionKey(widget.userId, friend.friendId);

    // Derive the beacon pattern the same way KeyExchangeService does at pairing
    // time, so radio beacons are recognised even without stored pairing data.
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
