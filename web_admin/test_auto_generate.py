#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""测试自动生成JSON文件的功能"""

import sys
from pathlib import Path

# 添加当前目录到path
sys.path.insert(0, str(Path(__file__).parent))

# 导入我们的函数
from server import get_all_data, generate_data_files, DATA_DIR

print("=== 测试自动生成JSON文件 ===")
print(f"数据目录: {DATA_DIR.absolute()}")
print()

# 1. 获取当前数据
print("1. 从数据库获取数据...")
data = get_all_data()
print(f"   - 隧道: {len(data['tunnels'])} 条")
print(f"   - 线路: {len(data['routes'])} 条")
print(f"   - 桩号: {len(data['stakes'])} 条")
print(f"   - 设施: {len(data['facilities'])} 条")
print()

# 2. 测试生成文件
print("2. 生成JSON文件...")
result = generate_data_files(data)
if result:
    print("   ✓ 生成成功!")
    print()
    print("检查data目录下的文件:")
    for f in DATA_DIR.glob('*.json'):
        print(f"  - {f.name}")
else:
    print("   ✗ 生成失败!")
print()

print("=== 测试完成 ===")
print()
print("如果测试通过，请重启服务器并再次测试!")
