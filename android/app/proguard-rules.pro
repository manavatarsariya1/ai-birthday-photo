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
