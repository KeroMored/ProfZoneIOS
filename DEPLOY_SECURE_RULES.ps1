# 🔐 Deploy Secure Firestore Rules (PowerShell)
# This script will backup current rules and deploy new secure rules

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "🔐 Deploying Secure Firestore Rules" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Step 1: Backup current rules
Write-Host "📦 Step 1: Backing up current rules..." -ForegroundColor Yellow
if (Test-Path "firestore.rules") {
    $timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
    $backupFile = "firestore.rules.backup.$timestamp"
    Copy-Item "firestore.rules" $backupFile
    Write-Host "✅ Backup created: $backupFile" -ForegroundColor Green
} else {
    Write-Host "⚠️  No existing rules found (first time deployment)" -ForegroundColor Yellow
}
Write-Host ""

# Step 2: Validate rules file exists
Write-Host "🔍 Step 2: Validating rules file..." -ForegroundColor Yellow
if (-not (Test-Path "firestore.rules")) {
    Write-Host "❌ Error: firestore.rules file not found!" -ForegroundColor Red
    exit 1
}
Write-Host "✅ Rules file found" -ForegroundColor Green
Write-Host ""

# Step 3: Show rules summary
Write-Host "📋 Step 3: Rules Summary" -ForegroundColor Yellow
Write-Host "------------------------" -ForegroundColor Yellow
$content = Get-Content "firestore.rules" -Raw
$matchCount = ([regex]::Matches($content, "match /")).Count
$functionCount = ([regex]::Matches($content, "function ")).Count
Write-Host "Total collections covered: $matchCount" -ForegroundColor Cyan
Write-Host "Helper functions defined: $functionCount" -ForegroundColor Cyan
Write-Host ""

# Step 4: Deploy to Firebase
Write-Host "🚀 Step 4: Deploying to Firebase..." -ForegroundColor Yellow
Write-Host ""
$confirmation = Read-Host "⚠️  Are you sure you want to deploy? (y/n)"

if ($confirmation -eq 'y' -or $confirmation -eq 'Y') {
    Write-Host "📤 Deploying rules..." -ForegroundColor Yellow
    firebase deploy --only firestore:rules
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host ""
        Write-Host "========================================" -ForegroundColor Green
        Write-Host "✅ Deployment Successful!" -ForegroundColor Green
        Write-Host "========================================" -ForegroundColor Green
        Write-Host ""
        Write-Host "📋 Next Steps:" -ForegroundColor Cyan
        Write-Host "1. Test Student QR Login" -ForegroundColor White
        Write-Host "2. Test Teacher Login" -ForegroundColor White
        Write-Host "3. Test Admin Login" -ForegroundColor White
        Write-Host "4. Test Data Access (read own data)" -ForegroundColor White
        Write-Host "5. Monitor Firebase Console for errors" -ForegroundColor White
        Write-Host ""
        Write-Host "📖 See TEST_NEW_RULES.md for detailed testing plan" -ForegroundColor Yellow
        Write-Host ""
        Write-Host "🔄 Rollback command (if needed):" -ForegroundColor Red
        Write-Host "   Copy-Item firestore.rules.backup.* firestore.rules" -ForegroundColor Red
        Write-Host "   firebase deploy --only firestore:rules" -ForegroundColor Red
        Write-Host ""
    } else {
        Write-Host ""
        Write-Host "========================================" -ForegroundColor Red
        Write-Host "❌ Deployment Failed!" -ForegroundColor Red
        Write-Host "========================================" -ForegroundColor Red
        Write-Host ""
        Write-Host "Please check the error message above" -ForegroundColor Yellow
        Write-Host "Rules file: firestore.rules" -ForegroundColor Yellow
        exit 1
    }
} else {
    Write-Host ""
    Write-Host "❌ Deployment cancelled" -ForegroundColor Red
    Write-Host ""
}
