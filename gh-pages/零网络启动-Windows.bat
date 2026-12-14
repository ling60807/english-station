@echo off
chcp 65001 >nul
cd /d "%~dp0"
echo 英语跃迁站 · 零网络随身版
echo ==============================
echo.
where python >nul 2>nul
if errorlevel 1 (
  echo X 未找到 Python。请先安装：https://www.python.org/downloads/
  echo    安装时记得勾选 "Add Python to PATH"
  echo.
  pause
  exit /b
)
set IP=127.0.0.1
for /f "tokens=2 delims=:" %%a in ('ipconfig ^| findstr /c:"IPv4"') do set IP=%%a
set IP=%IP: =%
echo 本机打开：            http://localhost:8123/index.html
echo 手机/平板（同一Wi-Fi）：http://%IP%:8123/index.html
echo.
echo 完全不需要外网；保持此窗口打开即服务运行。
echo.
start "" http://localhost:8123/index.html
python serve.py 8123
