# Keep fbjni, MMKV, and NitroUI JNI classes called from native C++ (JNI_OnLoad).
-keep class com.facebook.jni.** { *; }
-keep class com.tencent.mmkv.** { *; }
-keep class com.margelo.nitroui.** { *; }
