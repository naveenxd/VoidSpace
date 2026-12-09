# onnxruntime (FFI plugin) - keep native-facing classes
-keep class ai.onnxruntime.** { *; }
-dontwarn ai.onnxruntime.**
# Flutter deferred components / Play core are optional
-dontwarn com.google.android.play.core.**
