# Firebase & Firestore keeps (prevents query crashes)
-keep class com.google.firebase.** { *; }
-keep class io.grpc.** { *; }  # Firestore gRPC
-dontwarn com.google.firebase.**
-dontwarn io.grpc.**

# flutter_local_notifications keeps (for init crashes)
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keep class io.flutter.plugins.flutter_local_notifications.** { *; }
-dontwarn com.dexterous.flutterlocalnotifications.**
-dontwarn io.flutter.plugins.flutter_local_notifications.**

# General Flutter/JSON keeps
-keepattributes Signature
-keepattributes *Annotation*
-keep class sun.misc.Unsafe { *; }
-keep class com.google.gson.** { *; }