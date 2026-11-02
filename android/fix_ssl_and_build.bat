@echo off
echo ===================================
echo Fix SSL and Build Release AAB
echo ===================================
echo.

REM Stop any running Gradle daemons
echo [1/5] Stopping Gradle daemons...
call gradlew --stop
timeout /t 2 /nobreak >nul

REM Clean build
echo.
echo [2/5] Cleaning build...
call gradlew clean --no-daemon
timeout /t 2 /nobreak >nul

REM Clear Gradle cache
echo.
echo [3/5] Clearing Gradle cache...
if exist "%USERPROFILE%\.gradle\caches" (
    rmdir /s /q "%USERPROFILE%\.gradle\caches" 2>nul
)
timeout /t 2 /nobreak >nul

REM Try to download dependencies first
echo.
echo [4/5] Downloading dependencies...
call gradlew --refresh-dependencies --no-daemon
timeout /t 2 /nobreak >nul

REM Build release
echo.
echo [5/5] Building release AAB...
cd ..
call flutter build appbundle --release

echo.
echo ===================================
echo Build process completed!
echo ===================================
pause
