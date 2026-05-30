#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
隧道养护数据管理系统 - 本地服务器
提供SQLite数据库和REST API
"""

import os
import json
import sqlite3
from http.server import HTTPServer, SimpleHTTPRequestHandler
from pathlib import Path

# 获取当前脚本所在目录
BASE_DIR = Path(__file__).parent
DATA_DIR = BASE_DIR / 'data'
DB_PATH = DATA_DIR / 'tunnel.db'

# 确保data目录存在
DATA_DIR.mkdir(exist_ok=True)

def init_db():
    """初始化数据库，创建表结构"""
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    
    # 创建tunnels表
    cursor.execute('''
        CREATE TABLE IF NOT EXISTS tunnels (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            createdAt TEXT
        )
    ''')
    
    # 创建routes表
    cursor.execute('''
        CREATE TABLE IF NOT EXISTS routes (
            id TEXT PRIMARY KEY,
            tunnelId TEXT NOT NULL,
            routeName TEXT NOT NULL,
            routeCode TEXT,
            sortNum INTEGER,
            startStation REAL,
            endStation REAL,
            createdAt TEXT
        )
    ''')
    
    # 创建stakes表
    cursor.execute('''
        CREATE TABLE IF NOT EXISTS stakes (
            id TEXT PRIMARY KEY,
            routeId TEXT NOT NULL,
            stationCode TEXT NOT NULL,
            totalMeter REAL NOT NULL,
            longitude REAL,
            latitude REAL,
            createdAt TEXT
        )
    ''')
    
    # 创建facilities表
    cursor.execute('''
        CREATE TABLE IF NOT EXISTS facilities (
            id TEXT PRIMARY KEY,
            tunnelId TEXT NOT NULL,
            routeId TEXT NOT NULL,
            type TEXT NOT NULL,
            stationCode TEXT NOT NULL,
            createdAt TEXT
        )
    ''')
    
    # 创建facilityTypes表
    cursor.execute('''
        CREATE TABLE IF NOT EXISTS facilityTypes (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL
        )
    ''')
    
    # 检查是否有默认的设施类型数据，没有就初始化
    cursor.execute('SELECT COUNT(*) FROM facilityTypes')
    if cursor.fetchone()[0] == 0:
        default_types = [
            ('camera', '摄像机'),
            ('infoBoard', '情报板'),
            ('fireBox', '消防箱'),
            ('fan', '风机'),
            ('light', '灯具'),
            ('phone', '紧急电话'),
            ('escape', '逃生通道'),
            ('other', '其他')
        ]
        cursor.executemany('INSERT INTO facilityTypes (id, name) VALUES (?, ?)', default_types)
    
    conn.commit()
    conn.close()

def get_db_connection():
    """获取数据库连接"""
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    return conn

def get_all_data():
    """获取所有数据"""
    conn = get_db_connection()
    cursor = conn.cursor()
    
    # 获取tunnels
    cursor.execute('SELECT * FROM tunnels')
    tunnels = [dict(row) for row in cursor.fetchall()]
    
    # 获取routes
    cursor.execute('SELECT * FROM routes')
    routes = [dict(row) for row in cursor.fetchall()]
    
    # 获取stakes
    cursor.execute('SELECT * FROM stakes')
    stakes = [dict(row) for row in cursor.fetchall()]
    
    # 获取facilities
    cursor.execute('SELECT * FROM facilities')
    facilities = [dict(row) for row in cursor.fetchall()]
    
    # 获取facilityTypes
    cursor.execute('SELECT * FROM facilityTypes')
    facilityTypes = [dict(row) for row in cursor.fetchall()]
    
    conn.close()
    
    return {
        'tunnels': tunnels,
        'routes': routes,
        'stakes': stakes,
        'facilities': facilities,
        'facilityTypes': facilityTypes
    }

def generate_data_files(data):
    """生成数据文件到data目录"""
    try:
        # 生成各个JSON文件
        files_to_generate = {
            'tunnels.json': data.get('tunnels', []),
            'routes.json': data.get('routes', []),
            'stakes.json': data.get('stakes', []),
            'facilities.json': data.get('facilities', []),
            'facilityTypes.json': data.get('facilityTypes', [])
        }
        
        for filename, file_data in files_to_generate.items():
            filepath = DATA_DIR / filename
            with open(filepath, 'w', encoding='utf-8') as f:
                json.dump(file_data, f, ensure_ascii=False, indent=2)
        
        # 生成stats.json
        stats = {
            'tunnels': len(data.get('tunnels', [])),
            'routes': len(data.get('routes', [])),
            'stakes': len(data.get('stakes', [])),
            'facilities': len(data.get('facilities', [])),
            'facilityTypes': len(data.get('facilityTypes', []))
        }
        stats_filepath = DATA_DIR / 'stats.json'
        with open(stats_filepath, 'w', encoding='utf-8') as f:
            json.dump(stats, f, ensure_ascii=False, indent=2)
        
        print(f'已自动生成 {len(files_to_generate) + 1} 个数据文件到 data/ 目录')
        return True
    except Exception as e:
        print(f'生成数据文件失败: {e}')
        return False

def save_all_data(data):
    """保存所有数据（清空并重新插入）"""
    conn = get_db_connection()
    cursor = conn.cursor()
    
    try:
        # 清空所有表
        for table in ['tunnels', 'routes', 'stakes', 'facilities', 'facilityTypes']:
            cursor.execute(f'DELETE FROM {table}')
        
        # 保存tunnels
        for item in data.get('tunnels', []):
            cursor.execute('''
                INSERT INTO tunnels (id, name, createdAt)
                VALUES (?, ?, ?)
            ''', (item.get('id'), item.get('name'), item.get('createdAt')))
        
        # 保存routes
        for item in data.get('routes', []):
            cursor.execute('''
                INSERT INTO routes (id, tunnelId, routeName, routeCode, sortNum, startStation, endStation, createdAt)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            ''', (item.get('id'), item.get('tunnelId'), item.get('routeName'),
                   item.get('routeCode'), item.get('sortNum'), item.get('startStation'),
                   item.get('endStation'), item.get('createdAt')))
        
        # 保存stakes
        for item in data.get('stakes', []):
            cursor.execute('''
                INSERT INTO stakes (id, routeId, stationCode, totalMeter, longitude, latitude, createdAt)
                VALUES (?, ?, ?, ?, ?, ?, ?)
            ''', (item.get('id'), item.get('routeId'), item.get('stationCode'),
                   item.get('totalMeter'), item.get('longitude'), item.get('latitude'),
                   item.get('createdAt')))
        
        # 保存facilities
        for item in data.get('facilities', []):
            cursor.execute('''
                INSERT INTO facilities (id, tunnelId, routeId, type, stationCode, createdAt)
                VALUES (?, ?, ?, ?, ?, ?)
            ''', (item.get('id'), item.get('tunnelId'), item.get('routeId'),
                   item.get('type'), item.get('stationCode'), item.get('createdAt')))
        
        # 保存facilityTypes
        for item in data.get('facilityTypes', []):
            cursor.execute('''
                INSERT INTO facilityTypes (id, name)
                VALUES (?, ?)
            ''', (item.get('id'), item.get('name')))
        
        conn.commit()
        
        # 自动生成数据文件
        generate_data_files(data)
        
        return True
    except Exception as e:
        conn.rollback()
        print(f'保存数据失败: {e}')
        return False
    finally:
        conn.close()

class CustomHandler(SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(BASE_DIR), **kwargs)
    
    def _send_json_response(self, data, status=200):
        self.send_response(status)
        self.send_header('Content-Type', 'application/json')
        self.send_header('Access-Control-Allow-Origin', '*')
        self.send_header('Access-Control-Allow-Methods', 'GET, POST, OPTIONS')
        self.send_header('Access-Control-Allow-Headers', 'Content-Type')
        self.end_headers()
        self.wfile.write(json.dumps(data, ensure_ascii=False).encode('utf-8'))
    
    def do_OPTIONS(self):
        self.send_response(200)
        self.send_header('Access-Control-Allow-Origin', '*')
        self.send_header('Access-Control-Allow-Methods', 'GET, POST, OPTIONS')
        self.send_header('Access-Control-Allow-Headers', 'Content-Type')
        self.end_headers()
    
    def do_GET(self):
        if self.path == '/api/data':
            data = get_all_data()
            self._send_json_response({'success': True, 'data': data})
        elif self.path.endswith('.json'):
            filepath = BASE_DIR / self.path.lstrip('/')
            if filepath.exists():
                self.send_response(200)
                self.send_header('Content-Type', 'application/json; charset=utf-8')
                self.send_header('Access-Control-Allow-Origin', '*')
                self.end_headers()
                with open(filepath, 'rb') as f:
                    self.wfile.write(f.read())
            else:
                self.send_error(404, 'File not found')
        else:
            super().do_GET()
    
    def do_POST(self):
        try:
            content_length = int(self.headers['Content-Length'])
            post_data = self.rfile.read(content_length)
            data = json.loads(post_data.decode('utf-8'))
            
            if self.path == '/api/data':
                success = save_all_data(data)
                if success:
                    self._send_json_response({'success': True, 'message': '数据保存成功'})
                else:
                    self._send_json_response({'success': False, 'message': '数据保存失败'}, 500)
            elif self.path == '/save-data':
                saved_files = []
                for filename, file_data in data.items():
                    filepath = DATA_DIR / filename
                    with open(filepath, 'w', encoding='utf-8') as f:
                        json.dump(file_data, f, ensure_ascii=False, indent=2)
                    saved_files.append(str(filepath))
                self._send_json_response({'success': True, 'message': f'成功保存 {len(saved_files)} 个文件', 'files': saved_files})
            else:
                self._send_json_response({'success': False, 'message': '未知的API路径'}, 404)
        except Exception as e:
            self._send_json_response({'success': False, 'message': str(e)}, 500)

def run_server(port=90):
    # 初始化数据库
    init_db()
    print('数据库初始化完成')
    
    # 检查是否需要生成数据文件
    required_files = ['tunnels.json', 'routes.json', 'stakes.json', 
                      'facilities.json', 'facilityTypes.json', 'stats.json']
    existing_files = [f for f in required_files if (DATA_DIR / f).exists()]
    
    if len(existing_files) < len(required_files):
        print('检测到数据文件不完整，正在从数据库生成...')
        data = get_all_data()
        generate_data_files(data)
    
    server_address = ('', port)
    httpd = HTTPServer(server_address, CustomHandler)
    
    print(f'服务器已启动！')
    print(f'访问地址: http://localhost:{port}')
    print(f'数据库: {DB_PATH.absolute()}')
    print(f'数据目录: {DATA_DIR.absolute()}')
    print(f'按 Ctrl+C 停止服务器\n')
    
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        print('\n服务器已停止')
        httpd.shutdown()

if __name__ == '__main__':
    run_server()
