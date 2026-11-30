@echo off
echo ========================================================
echo Building Ecommerce App for Vercel: https://backend-ivory-gamma-32.vercel.app
echo ========================================================

cd flutter_app

echo.
echo [1/2] Building Flutter Web...
call flutter build web --release --dart-define=API_URL=https://backend-ivory-gamma-32.vercel.app/api/v1
if %ERRORLEVEL% NEQ 0 (
    echo Error building Flutter Web!
    exit /b %ERRORLEVEL%
)

echo.
echo [2/2] Building Flutter Android APK...
call flutter build apk --release --dart-define=API_URL=https://backend-ivory-gamma-32.vercel.app/api/v1
if %ERRORLEVEL% NEQ 0 (
    echo Error building Flutter APK!
    exit /b %ERRORLEVEL%
)

cd ..

echo.
echo ========================================================
echo SUCCESS! Production Builds Created:
echo - Flutter Web: flutter_app\build\web
echo - Android APK: flutter_app\build\app\outputs\flutter-apk\app-release.apk
echo ========================================================
pause
