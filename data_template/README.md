# 数据模板使用说明

## 文件说明

本目录包含4个CSV数据模板文件，可用Excel打开和编辑。

| 文件名 | 说明 |
|---|---|
| `1_隧道数据.csv` | 隧道基本信息 |
| `2_线路数据.csv` | 隧道内的线路/匝道信息 |
| `3_百米桩数据.csv` | 百米桩GPS坐标数据 |
| `4_设施数据.csv` | 机电设施信息 |

## 使用方法

1. 用Excel打开对应的CSV文件
2. 根据模板添加、编辑数据
3. 保存为CSV格式（不要改变编码格式）
4. 在WEB管理端可导入这些数据

## 数据字段说明

### 隧道数据 (1_隧道数据.csv)
| 字段 | 说明 |
|---|---|
| id | 隧道唯一标识（可自定义，建议格式：tunnel_xxx） |
| name | 隧道名称 |

### 线路数据 (2_线路数据.csv)
| 字段 | 说明 |
|---|---|
| id | 线路唯一标识 |
| tunnelId | 所属隧道ID |
| routeName | 线路名称（如：左线、右线） |
| routeCode | 桩号前缀（如：LK、RK、A） |
| sortNum | 排序号 |
| startStation | 起点总米数 |
| endStation | 终点总米数 |

### 百米桩数据 (3_百米桩数据.csv)
| 字段 | 说明 |
|---|---|
| id | 百米桩唯一标识 |
| routeId | 所属线路ID |
| stationCode | 桩号（如：LK0+000） |
| totalMeter | 总米数（如：LK0+100 = 100） |
| latitude | 纬度 |
| longitude | 经度 |
| accuracy | GPS精度（米） |

### 设施数据 (4_设施数据.csv)
| 字段 | 说明 |
|---|---|
| id | 设施唯一标识 |
| tunnelId | 所属隧道ID |
| routeId | 所属线路ID |
| type | 设施类型（camera/infoBoard/fireBox/fan/light/phone/escape/other） |
| stationCode | 桩号 |
| latitude | 纬度 |
| longitude | 经度 |

## 设施类型对应表

| 代码 | 中文名称 | 图标 |
|---|---|---|
| camera | 摄像机 | 📷 |
| infoBoard | 情报板 | 📋 |
| fireBox | 消防箱 | 🔥 |
| fan | 风机 | 💨 |
| light | 灯具 | 💡 |
| phone | 紧急电话 | 📞 |
| escape | 逃生通道 | 🚪 |
| other | 其他 | ⚙️ |
