# Vuforia's native library finds its Java classes by name. Nothing in our code refers to them, so a
# release build would strip them and AR would hang while starting.
-keep class com.vuforia.** { *; }
