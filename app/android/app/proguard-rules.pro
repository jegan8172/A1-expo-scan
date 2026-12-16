# google_mlkit_text_recognition references the Chinese, Devanagari, Japanese
# and Korean recognizers, but the app only bundles the Latin one.
# Tell R8 not to fail on those optional classes.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
-keep class com.google.mlkit.** { *; }
