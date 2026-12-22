# Script to call subscribeExistingStudents Cloud Function
# Run this from PowerShell

Write-Host "🚀 Calling subscribeExistingStudents Cloud Function..." -ForegroundColor Cyan
Write-Host ""

# Get Firebase ID token
Write-Host "📝 Step 1: Getting Firebase auth token..." -ForegroundColor Yellow
$token = firebase login:ci --no-localhost 2>&1

# Alternative: Direct curl call without auth (if function allows unauthenticated calls)
Write-Host "📤 Step 2: Calling the function..." -ForegroundColor Yellow
Write-Host ""

$url = "https://us-central1-e-learning-24acd.cloudfunctions.net/subscribeExistingStudents"
$body = '{"data":{}}'

try {
    $response = Invoke-RestMethod -Uri $url -Method Post -Body $body -ContentType "application/json"
    
    Write-Host "✅ SUCCESS!" -ForegroundColor Green
    Write-Host ""
    Write-Host "📊 Results:" -ForegroundColor Cyan
    Write-Host ($response | ConvertTo-Json -Depth 10)
    
} catch {
    Write-Host "❌ Error calling function:" -ForegroundColor Red
    Write-Host $_.Exception.Message
    Write-Host ""
    Write-Host "💡 The function might require authentication." -ForegroundColor Yellow
    Write-Host "   Try using Firebase CLI or gcloud instead." -ForegroundColor Yellow
}

Write-Host ""
Write-Host "Press any key to exit..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
