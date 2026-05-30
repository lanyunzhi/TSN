@echo off
chcp 65001 >nul
echo ========================================
echo 隧道养护数据管理系统 - 本地服务器
echo ========================================
echo.
echo 正在启动服务器...
echo.
python server.py
if errorlevel 1 (
    echo.
    echo 启动失败！请确保已安装 Python。
    pause
)
