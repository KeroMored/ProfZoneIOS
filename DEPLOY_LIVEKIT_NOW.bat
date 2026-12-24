@echo off
echo ==========================================
echo   LiveKit Setup - Automated Deployment
echo ==========================================
echo.

REM Step 1: Configure Firebase
echo [1/5] Configuring Firebase Functions...
call firebase functions:config:set livekit.url="wss://profzone-owjh3vs5.livekit.cloud"
call firebase functions:config:set livekit.api_key="APIRdcw3J6hT7BK"
call firebase functions:config:set livekit.api_secret="mmq3ickTfgWjUkuoUr4OsZEZytqelaya2oHmSRnK8mC"
echo.

REM Step 2: Verify Config
echo [2/5] Verifying configuration...
call firebase functions:config:get
echo.

REM Step 3: Install LiveKit SDK
echo [3/5] Installing LiveKit SDK...
cd functions
call npm install livekit-server-sdk
cd ..
echo.

REM Step 4: Deploy Functions
echo [4/5] Deploying Cloud Functions (this may take 3-5 minutes)...
call firebase deploy --only functions
echo.

REM Step 5: Deploy Firestore Rules
echo [5/5] Deploying Firestore Rules...
call firebase deploy --only firestore:rules
echo.

echo ==========================================
echo   Deployment Complete!
echo ==========================================
echo.
echo Next steps:
echo 1. Run: flutter run
echo 2. Test live streaming feature
echo.
pause
