@echo off
echo ========================================
echo   ProfZone - Release Build Script
echo ========================================
echo.

:menu
echo Select build type:
echo 1. Build App Bundle (AAB) for Google Play
echo 2. Build APK for testing
echo 3. Build both AAB and APK
echo 4. Clean build cache first, then build
echo 5. Exit
echo.
set /p choice="Enter your choice (1-5): "

if "%choice%"=="1" goto build_aab
if "%choice%"=="2" goto build_apk
if "%choice%"=="3" goto build_both
if "%choice%"=="4" goto clean_build
if "%choice%"=="5" goto end
echo Invalid choice. Please try again.
echo.
goto menu

:build_aab
echo.
echo ========================================
echo Building App Bundle (AAB)...
echo ========================================
flutter build appbundle --release
echo.
echo AAB file location:
echo build\app\outputs\bundle\release\app-release.aab
echo.
echo This file is ready to upload to Google Play Console!
pause
goto menu

:build_apk
echo.
echo ========================================
echo Building APK...
echo ========================================
flutter build apk --release
echo.
echo APK file location:
echo build\app\outputs\flutter-apk\app-release.apk
echo.
echo Install this APK on your device for testing.
pause
goto menu

:build_both
echo.
echo ========================================
echo Building both AAB and APK...
echo ========================================
echo.
echo Building App Bundle...
flutter build appbundle --release
echo.
echo Building APK...
flutter build apk --release
echo.
echo ========================================
echo Build complete!
echo ========================================
echo.
echo AAB: build\app\outputs\bundle\release\app-release.aab
echo APK: build\app\outputs\flutter-apk\app-release.apk
echo.
pause
goto menu

:clean_build
echo.
echo ========================================
echo Cleaning build cache...
echo ========================================
flutter clean
echo.
echo Getting dependencies...
flutter pub get
echo.
echo Building release APK...
flutter build apk --release
echo.
echo Building release AAB...
flutter build appbundle --release
echo.
echo ========================================
echo Clean build complete!
echo ========================================
pause
goto menu

:end
echo.
echo Goodbye!
exit
