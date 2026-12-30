# قواعد R8 لدايرة. القصد: نقلل حجم الـAPK من غير ما نكسر أي حاجة بتشتغل بالـreflection.

-keepattributes Signature,InnerClasses,EnclosingMethod,*Annotation*
-dontwarn kotlinx.**
-dontwarn io.flutter.embedding.**

# Flutter والـplugins: نقطة الدخول والنيتف.
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.plugin.common.** { *; }
-keepclassmembers class * {
    native <methods>;
}

# LiveKit (المكالمات الصوتية في غرف المذاكرة) بيستخدم JNI وreflection.
-keep class io.livekit.** { *; }
-keep class livekit.** { *; }
-dontwarn io.livekit.**
-dontwarn livekit.**

# إشعارات محلية: GSON models.
-keep class com.dexterous.** { *; }
-keep class com.google.gson.** { *; }
-keepclassmembers class com.dexterous.flutterlocalnotifications.** { *; }

# Firebase Messaging وPlay Core.
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**
-dontwarn com.google.android.play.core.**

# url_launcher / share / path_provider / secure storage (JNI + reflection).
-keep class androidx.security.crypto.** { *; }
-dontwarn androidx.security.crypto.**

# أي موديل بيتقرا من JSON بالاسم.
-keepclassmembers class * {
    @com.google.gson.annotations.SerializedName <fields>;
}
