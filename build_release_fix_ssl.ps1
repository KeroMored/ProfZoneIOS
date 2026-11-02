# PowerShell script to fix SSL and build release
Write-Host "====================================" -ForegroundColor Cyan
Write-Host "Fix SSL and Build Release AAB" -ForegroundColor Cyan
Write-Host "====================================" -ForegroundColor Cyan
Write-Host ""

# Set TLS to use TLS 1.2
Write-Host "[0/6] Setting TLS 1.2..." -ForegroundColor Yellow
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# Stop Gradle daemons
Write-Host "[1/6] Stopping Gradle daemons..." -ForegroundColor Yellow
Set-Location android
./gradlew --stop
Start-Sleep -Seconds 2

# Clean Flutter
Write-Host "[2/6] Cleaning Flutter..." -ForegroundColor Yellow
Set-Location ..
flutter clean
Start-Sleep -Seconds 2

# Clean Android build
Write-Host "[3/6] Cleaning Android build..." -ForegroundColor Yellow
if (Test-Path "android\.gradle") { Remove-Item -Recurse -Force "android\.gradle" -ErrorAction SilentlyContinue }
if (Test-Path "android\build") { Remove-Item -Recurse -Force "android\build" -ErrorAction SilentlyContinue }
if (Test-Path "android\app\build") { Remove-Item -Recurse -Force "android\app\build" -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 2

# Get pub dependencies
Write-Host "[4/6] Getting Flutter packages..." -ForegroundColor Yellow
flutter pub get
Start-Sleep -Seconds 2

# Try to build with init script
Write-Host "[5/6] Building release AAB with SSL fix..." -ForegroundColor Yellow
Set-Location android
./gradlew --init-script init.gradle.kts bundleRelease --no-daemon --refresh-dependencies
$exitCode1 = $LASTEXITCODE

if ($exitCode1 -eq 0) {
    Write-Host ""
    Write-Host "====================================" -ForegroundColor Green
    Write-Host "Build SUCCESS!" -ForegroundColor Green
    Write-Host "====================================" -ForegroundColor Green
    Write-Host ""
    Write-Host "AAB Location: android\app\build\outputs\bundle\release\app-release.aab" -ForegroundColor Cyan
} else {
    Write-Host ""
    Write-Host "[6/6] Trying Flutter build as fallback..." -ForegroundColor Yellow
    Set-Location ..
    flutter build appbundle --release
    $exitCode2 = $LASTEXITCODE
    
    if ($exitCode2 -eq 0) {
        Write-Host ""
        Write-Host "====================================" -ForegroundColor Green
        Write-Host "Build SUCCESS (via Flutter)!" -ForegroundColor Green
        Write-Host "====================================" -ForegroundColor Green
    } else {
        Write-Host ""
        Write-Host "====================================" -ForegroundColor Red
        Write-Host "Build FAILED!" -ForegroundColor Red
        Write-Host "====================================" -ForegroundColor Red
        Write-Host ""
        Write-Host "يرجى محاولة أحد الحلول التالية:" -ForegroundColor Yellow
        Write-Host "1. استخدم VPN أو غير شبكة الإنترنت" -ForegroundColor White
        Write-Host "2. استخدم Mobile Hotspot" -ForegroundColor White
        Write-Host "3. تحقق من إعدادات Firewall/Antivirus" -ForegroundColor White
        Write-Host "4. حاول من شبكة إنترنت أخرى" -ForegroundColor White
    }
}

Write-Host ""
Write-Host "Press any key to exit..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
