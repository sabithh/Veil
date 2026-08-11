# Veil ProGuard Rules
# Keeps Flutter and plugin classes from being stripped or mangled

-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class plugins.flutter.io.**  { *; }

# Supabase & Auth
-keep class com.supabase.** { *; }

# Cryptography & Local DB
-keep class com.tekartik.sqflite.** { *; }

# Firebase
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
