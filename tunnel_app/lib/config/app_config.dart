class AppConfig {
  static const String amapAndroidKey = 'e2a205853b593d080eb0023912abca72';
  static const String amapIOSKey = 'YOUR_AMAP_IOS_KEY';
  static const int locationUpdateInterval = 2000;
  static const int nearbyFacilityRange = 500; // 前方500米范围内的设施
  static const int nearbyStakeRange = 200;
  static const int httpTimeout = 10000;
  static const int autoMatchRouteRange = 500; // 自动匹配线路的最大距离（米）
  static const int defaultAnnounceDistance = 50; // 默认播报距离（米）
}
