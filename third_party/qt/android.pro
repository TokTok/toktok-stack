# Qt's C++ runtime and platform plugin invoke these classes over JNI, which R8
# cannot trace from Java bytecode.
-keep class org.qtproject.qt.android.** { *; }
-keep class androidx.core.content.FileProvider { *; }
-keep class androidx.core.provider.FontRequest { *; }
-keep class androidx.core.provider.FontsContractCompat { *; }
-keep class androidx.core.provider.FontsContractCompat$* { *; }
