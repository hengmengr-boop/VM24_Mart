@echo off
:: Check Administrator Privileges
net session >nul 2>&1
if %errorLevel% NEQ 0 (
    echo Requesting Administrator privileges...
    powershell -Command "Start-Process '%~0' -Verb RunAs"
    exit /b
)

echo.
echo Administrator privileges confirmed.
echo Adding www.vm24onlinemart.com and vm24onlinemart.com to hosts file...

echo 127.0.0.1 www.vm24onlinemart.com >> C:\Windows\System32\drivers\etc\hosts
echo 127.0.0.1 vm24onlinemart.com >> C:\Windows\System32\drivers\etc\hosts

ipconfig /flushdns

echo.
echo ========================================================
echo SUCCESS! Domain www.vm24onlinemart.com is mapped to 127.0.0.1!
echo ========================================================
pause
