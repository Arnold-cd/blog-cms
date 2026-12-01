# Flutter Embedding & App
-keep class sllk.kangleipak.app.** { *; }
-dontwarn io.flutter.**

# Google Mobile Ads & UMP (suppress warnings; consumer rules handle keeps)
-dontwarn com.google.android.gms.**
-dontwarn com.google.android.ump.**

# Google Play Billing (suppress warnings; consumer rules handle keeps)
-dontwarn com.android.billingclient.**
-dontwarn com.google.android.gms.internal.play_billing.**

# Google Play In-App Updates (Play Core)
-keep class com.google.android.play.core.appupdate.** { *; }
-keep class com.google.android.play.core.install.** { *; }
-dontwarn com.google.android.play.core.**

# Flutter PDFView & AndroidPdfViewer
-keep class io.endigo.plugins.pdfviewflutter.** { *; }
-keep class com.github.barteksc.pdfviewer.** { *; }
-keep class com.github.barteksc.pdfview.** { *; }
-keep class com.shockwave.** { *; }
-dontwarn com.github.barteksc.**
-dontwarn io.endigo.plugins.pdfviewflutter.**

# Flutter TTS
-keep class com.eyedeadevelopment.fluttertts.** { *; }
-dontwarn com.eyedeadevelopment.fluttertts.**

# Share Plus
-keep class dev.fluttercommunity.plus.** { *; }
-dontwarn dev.fluttercommunity.plus.**

# Sqflite
-keep class com.tekartik.sqflite.** { *; }
-dontwarn com.tekartik.sqflite.**

# JNI & FFI bindings (used by in_app_purchase / dart_lang / path_provider)
-keepclasseswithmembernames class * {
    native <methods>;
}
-keep class com.github.dart_lang.jni.** { *; }
-keep class com.github.dart_lang.jni_flutter.** { *; }
-dontwarn com.github.dart_lang.**

# AndroidX Room & WorkManager (preserve reflection constructors under R8 Full Mode)
-keep class * extends androidx.room.RoomDatabase {
    <init>();
}
-keep class androidx.work.impl.WorkDatabase_Impl {
    <init>();
}
-keep class * extends androidx.work.InputMerger {
    <init>();
}
-keep class * implements androidx.startup.Initializer {
    <init>();
}

# AndroidX warnings suppression (consumer rules handle required keeps)
-dontwarn androidx.window.**
-dontwarn androidx.datastore.**

# Kotlin & Coroutines ServiceLoader
-keep class kotlin.Metadata { *; }
-keepnames class kotlinx.coroutines.internal.MainDispatcherFactory
-keepnames class kotlinx.coroutines.CoroutineExceptionHandler
-keepclassmembers class kotlinx.coroutines.** {
    volatile <fields>;
}
-dontwarn kotlinx.coroutines.**

# Keep annotations and line numbers for crash deobfuscation
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod,SourceFile,LineNumberTable
