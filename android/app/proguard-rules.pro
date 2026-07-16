# Flutter release build proguard/R8 rules.
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.plugins.** { *; }

# AppsFlyer needs its runtime discovery reflection.
-keep class com.appsflyer.** { *; }
-dontwarn com.appsflyer.**

# Firebase Messaging + App Check runtime discovery.
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**

# webview_flutter internals.
-keep class io.flutter.plugins.webviewflutter.** { *; }

# Flutter deferred components reference Play Core — not used in this app.
-dontwarn com.google.android.play.core.**
-keep class com.google.android.play.core.** { *; }

# Clarity SDK.
-keep class com.microsoft.clarity.** { *; }
-dontwarn com.microsoft.clarity.**

# Suppress R8 missing-class warnings for optional runtime deps.
-ignorewarnings
