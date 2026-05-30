# 配置说明

## 高德地图API密钥配置

### Android配置

1. 打开 `android/local.properties` 文件
2. 添加或修改 `amap.api.key` 属性：

```properties
amap.api.key=你的高德地图Android API密钥
```

### iOS配置

1. 打开 `lib/config/app_config.dart` 文件
2. 修改 `amapIOSKey`：

```dart
static const String amapIOSKey = '你的高德地图iOS API密钥';
```

### Flutter端配置

打开 `lib/config/app_config.dart` 文件进行配置：

```dart
class AppConfig {
  static const String amapAndroidKey = '你的高德地图Android API密钥';
  static const String amapIOSKey = '你的高德地图iOS API密钥';
  static const int locationUpdateInterval = 2000;
  static const int nearbyFacilityRange = 500;
  static const int nearbyStakeRange = 200;
  static const int httpTimeout = 10000;
}
```

## 获取API密钥

1. 访问 [高德开放平台](https://lbs.amap.com/)
2. 注册账号并登录
3. 创建应用，获取Web服务API Key和Android/iOS平台的Key
