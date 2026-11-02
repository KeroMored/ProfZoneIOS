@echo off
echo ========================================
echo   ProfZone - Keystore Generator
echo ========================================
echo.
echo This script will create a keystore for signing your Android app.
echo.
echo IMPORTANT: Save the passwords you enter in a secure location!
echo.
pause

keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload

echo.
echo ========================================
echo   Keystore created successfully!
echo ========================================
echo.
echo File location: %CD%\upload-keystore.jks
echo.
echo NEXT STEPS:
echo 1. Create key.properties file with your passwords
echo 2. Keep upload-keystore.jks and key.properties secure
echo 3. DO NOT commit these files to git
echo.
pause
