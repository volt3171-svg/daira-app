# Prefer conservative reachability shrinking for the compact test build.
-dontoptimize
-dontobfuscate
# Flutter registration and WebRTC native method lookups.
-keep class io.flutter.plugins.GeneratedPluginRegistrant { *; }
-keep class org.webrtc.** { *; }
