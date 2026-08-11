// Veil App Constants

abstract class AppConstants {
  // API
  static const String defaultBaseUrl   = 'http://localhost:3000';
  static const String apiBaseUrl       = defaultBaseUrl;          // alias
  static const String wsPath           = '/ws';
  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 30);

  // Auth
  static const String jwtStorageKey          = 'veil_jwt_token';
  static const String userIdStorageKey        = 'veil_user_id';
  static const String usernameStorageKey      = 'veil_username';
  static const String publicKeyStorageKey     = 'veil_public_key';
  static const String privateKeyStorageKey    = 'veil_private_key';
  static const String x25519PublicKeyKey      = 'veil_x25519_public_key';
  static const String x25519PrivateKeyKey     = 'veil_x25519_private_key';
  // Stores the user ID whose FCM token must be deleted on next online session
  // (set when logout fails offline, cleared after successful cleanup).
  static const String pendingFcmDeleteKey     = 'veil_pending_fcm_delete';

  // Crypto
  static const int ed25519KeySeedBytes = 32;
  static const int aes256KeyBytes      = 32;
  static const int nonceBytes          = 24;
  static const int sessionKeyRotationHours = 1;

  // Radio / Beacon
  static const int defaultBeaconIntervalSeconds = 30;
  static const int beaconTimeoutSeconds         = 90;   // 3 missed beacons = offline
  static const int maxHops                      = 5;
  static const int maxPacketBytes               = 200;
  static const int messageRetryCount            = 3;
  static const int ackTimeoutSeconds            = 10;

  // Connectivity check
  static const int connectivityCheckIntervalSeconds = 10;

  // AI
  static const String freqModelAsset = 'assets/models/freq_model.tflite';
  static const int aiInferenceIntervalSeconds = 30;
  static const double freqSwitchThreshold    = 0.4;

  // UI
  static const Duration splashDuration      = Duration(seconds: 2);
  static const Duration snackBarDuration    = Duration(seconds: 3);
  static const Duration animationFast       = Duration(milliseconds: 200);
  static const Duration animationMedium     = Duration(milliseconds: 400);
  static const Duration animationSlow       = Duration(milliseconds: 600);

  // Local DB
  static const String localDbName = 'veil.db';
}
