# The Flutter engine and its plugins are reached by name at runtime.
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

# Android starts the activity by name, and it is the one entry point we keep.
-keep class com.madar.router.madar_app.MainActivity { *; }
