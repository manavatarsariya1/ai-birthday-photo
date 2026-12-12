# ── flutter_local_notifications (reminder notifications) ──────────────────
# Scheduled notifications are saved as JSON (Gson) and read back when the
# alarm fires. Without these rules R8 strips/renames the classes in release
# builds, so scheduled reminders silently never show.
-keep class com.dexterous.** { *; }

## Gson
-keepattributes Signature
-keepattributes *Annotation*
-keepattributes EnclosingMethod
-keepattributes InnerClasses
-dontwarn sun.misc.**
-keep class com.google.gson.** { *; }
-keep class * extends com.google.gson.TypeAdapter
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer
-keepclassmembers,allowobfuscation class * {
  @com.google.gson.annotations.SerializedName <fields>;
}
-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class * extends com.google.gson.reflect.TypeToken

# ── flutter_foreground_task (background generation polling) ───────────────
-keep class com.pravera.flutter_foreground_task.** { *; }

# ── No logcat output in release builds ──────────────────────────────────────
# R8 removes android.util.Log calls (ours and plugins'), so the live app
# prints nothing to logcat. Debug builds are not minified: logs stay there.
-assumenosideeffects class android.util.Log {
    public static boolean isLoggable(java.lang.String, int);
    public static int v(...);
    public static int d(...);
    public static int i(...);
    public static int w(...);
    public static int e(...);
    public static int wtf(...);
    public static int println(...);
}
