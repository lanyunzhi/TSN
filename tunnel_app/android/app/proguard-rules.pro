# 高德地图 3D 地图 SDK
-keep class com.amap.api.maps.** { *; }
-keep class com.autonavi.** { *; }
-keep class com.amap.api.trace.** { *; }
-keep class com.amap.api.navi.** { *; }

# 高德定位 SDK
-keep class com.amap.api.location.** { *; }
-keep class com.loc.** { *; }
-keep class com.amap.api.fence.** { *; }

# amap_flutter_map 插件
-keep class com.amap.flutter.map.** { *; }
-keep class com.amap.flutter.location.** { *; }

# 防止 native 方法被混淆
-keepclasseswithmembernames class * {
    native <methods>;
}

# 保留所有 Parcelable 实现
-keep class * implements android.os.Parcelable {
    public static final android.os.Parcelable$Creator *;
}

# 保留所有实现 Serializable 的类
-keep class * implements java.io.Serializable { *; }

# 保留注解
-keepattributes *Annotation*

# 保留反射用的类
-keepattributes Signature
-keepattributes EnclosingMethod