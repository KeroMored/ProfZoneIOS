# PowerShell Script للتحويل الشامل للنسب المئوية
# هيحول كل الأحجام الثابتة لنسب من الشاشة

Write-Host "🚀 Starting MASSIVE Responsive Conversion..." -ForegroundColor Green
Write-Host "================================================" -ForegroundColor Cyan

# Get all presentation layer files
$files = Get-ChildItem -Path "lib" -Recurse -Include "*.dart" -File | Where-Object { 
    $_.FullName -like "*presentation*screens*" -or 
    $_.FullName -like "*presentation*widgets*" -or
    $_.FullName -like "*shared*widgets*"
}

Write-Host "📂 Found $($files.Count) files to convert" -ForegroundColor Yellow

$totalFiles = $files.Count
$processedFiles = 0
$modifiedFiles = 0
$totalReplacements = 0

foreach ($file in $files) {
    $processedFiles++
    $fileName = $file.Name
    $progress = [math]::Round(($processedFiles / $totalFiles) * 100, 1)
    
    Write-Host "[$progress%] Processing: $fileName" -ForegroundColor Cyan
    
    try {
        $content = Get-Content $file.FullName -Raw -Encoding UTF8
        if (-not $content) { continue }
        
        $originalContent = $content
        $fileModified = $false
        $fileReplacements = 0
        
        # 1. Add import if not present
        if ($content -notmatch "import.*responsive_helper\.dart" -and 
            $content -match "import 'package:flutter/material\.dart';") {
            $importLine = "import '../../../../../../core/utils/responsive_helper.dart';"
            $content = $content -replace "(import 'package:flutter/material\.dart';)", "`$1`n$importLine"
            $fileModified = $true
            Write-Host "  ✓ Added import" -ForegroundColor Green
        }
        
        # 2. Convert width values
        # width: 100 -> width: context.w(25)
        $widthPattern = '(?<![a-zA-Z])width:\s*(\d+(?:\.\d+)?)(?!\s*[a-zA-Z\*\+\-\/])'
        $widthMatches = [regex]::Matches($content, $widthPattern)
        foreach ($match in $widthMatches) {
            $value = [double]$match.Groups[1].Value
            $percentage = [math]::Round($value / 4, 1) # تقريب: 100px = 25% من 400px screen
            if ($percentage -gt 100) { $percentage = 90 }
            if ($percentage -lt 5) { $percentage = 5 }
            
            $oldText = $match.Value
            $newText = "width: context.w($percentage)"
            $content = $content.Replace($oldText, $newText)
            $fileModified = $true
            $fileReplacements++
        }
        
        # 3. Convert height values  
        # height: 200 -> height: context.h(25)
        $heightPattern = '(?<![a-zA-Z])height:\s*(\d+(?:\.\d+)?)(?!\s*[a-zA-Z\*\+\-\/])'
        $heightMatches = [regex]::Matches($content, $heightPattern)
        foreach ($match in $heightMatches) {
            $value = [double]$match.Groups[1].Value
            $percentage = [math]::Round($value / 8, 1) # تقريب: 200px = 25% من 800px screen
            if ($percentage -gt 50) { $percentage = 40 }
            if ($percentage -lt 5) { $percentage = 5 }
            
            $oldText = $match.Value
            $newText = "height: context.h($percentage)"
            $content = $content.Replace($oldText, $newText)
            $fileModified = $true
            $fileReplacements++
        }
        
        # 4. Convert fontSize
        # fontSize: 16 -> fontSize: context.f(4)
        $fontPattern = 'fontSize:\s*(\d+(?:\.\d+)?)'
        $fontMatches = [regex]::Matches($content, $fontPattern)
        foreach ($match in $fontMatches) {
            $value = [double]$match.Groups[1].Value
            $percentage = [math]::Round($value / 4, 1) # 16px = 4% من 400px
            if ($percentage -gt 10) { $percentage = 8 }
            if ($percentage -lt 2.5) { $percentage = 3 }
            
            $oldText = $match.Value
            $newText = "fontSize: context.f($percentage)"
            $content = $content.Replace($oldText, $newText)
            $fileModified = $true
            $fileReplacements++
        }
        
        # 5. Convert Icon sizes
        # size: 24 -> size: context.icon(6)
        $iconPattern = 'size:\s*(\d+(?:\.\d+)?)'
        $iconMatches = [regex]::Matches($content, $iconPattern)
        foreach ($match in $iconMatches) {
            $value = [double]$match.Groups[1].Value
            $percentage = [math]::Round($value / 4, 1)
            if ($percentage -gt 12) { $percentage = 10 }
            if ($percentage -lt 3) { $percentage = 4 }
            
            $oldText = $match.Value
            $newText = "size: context.icon($percentage)"
            $content = $content.Replace($oldText, $newText)
            $fileModified = $true
            $fileReplacements++
        }
        
        # 6. Convert EdgeInsets values
        # EdgeInsets.all(16) -> EdgeInsets.all(context.w(4))
        $edgePattern = 'EdgeInsets\.all\((\d+(?:\.\d+)?)\)'
        $edgeMatches = [regex]::Matches($content, $edgePattern)
        foreach ($match in $edgeMatches) {
            $value = [double]$match.Groups[1].Value
            $percentage = [math]::Round($value / 4, 1)
            if ($percentage -gt 10) { $percentage = 8 }
            if ($percentage -lt 1) { $percentage = 1 }
            
            $oldText = $match.Value
            $newText = "EdgeInsets.all(context.w($percentage))"
            $content = $content.Replace($oldText, $newText)
            $fileModified = $true
            $fileReplacements++
        }
        
        # 7. Convert SizedBox values
        # SizedBox(height: 16) -> SizedBox(height: context.w(4))
        $sizedPattern = 'SizedBox\((width|height):\s*(\d+(?:\.\d+)?)\)'
        $sizedMatches = [regex]::Matches($content, $sizedPattern)
        foreach ($match in $sizedMatches) {
            $dimension = $match.Groups[1].Value
            $value = [double]$match.Groups[2].Value
            $percentage = [math]::Round($value / 4, 1)
            
            if ($dimension -eq "height") {
                $percentage = [math]::Round($value / 8, 1)
                if ($percentage -gt 20) { $percentage = 15 }
            } else {
                if ($percentage -gt 50) { $percentage = 40 }
            }
            
            if ($percentage -lt 1) { $percentage = 1 }
            
            $oldText = $match.Value
            if ($dimension -eq "height") {
                $newText = "SizedBox(height: context.h($percentage))"
            } else {
                $newText = "SizedBox(width: context.w($percentage))"
            }
            $content = $content.Replace($oldText, $newText)
            $fileModified = $true
            $fileReplacements++
        }
        
        # 8. Convert BorderRadius
        # BorderRadius.circular(12) -> BorderRadius.circular(context.w(3))
        $radiusPattern = 'BorderRadius\.circular\((\d+(?:\.\d+)?)\)'
        $radiusMatches = [regex]::Matches($content, $radiusPattern)
        foreach ($match in $radiusMatches) {
            $value = [double]$match.Groups[1].Value
            $percentage = [math]::Round($value / 4, 1)
            if ($percentage -gt 8) { $percentage = 6 }
            if ($percentage -lt 1) { $percentage = 1.5 }
            
            $oldText = $match.Value
            $newText = "BorderRadius.circular(context.w($percentage))"
            $content = $content.Replace($oldText, $newText)
            $fileModified = $true
            $fileReplacements++
        }
        
        # Save if modified
        if ($fileModified -and $content -ne $originalContent) {
            # Create backup
            $backupPath = "$($file.FullName).backup"
            if (-not (Test-Path $backupPath)) {
                Copy-Item $file.FullName $backupPath -Force
            }
            
            # Save converted file
            Set-Content -Path $file.FullName -Value $content -Encoding UTF8 -NoNewline
            $modifiedFiles++
            $totalReplacements += $fileReplacements
            Write-Host "  ✅ Modified: $fileReplacements replacements" -ForegroundColor Green
        } else {
            Write-Host "  ⏭️  Skipped (no changes)" -ForegroundColor Gray
        }
        
    } catch {
        Write-Host "  ❌ Error: $_" -ForegroundColor Red
    }
}

Write-Host "`n================================================" -ForegroundColor Cyan
Write-Host "🎉 CONVERSION COMPLETE!" -ForegroundColor Green
Write-Host "================================================" -ForegroundColor Cyan
Write-Host "📊 Statistics:" -ForegroundColor Yellow
Write-Host "   Total Files Processed: $processedFiles" -ForegroundColor White
Write-Host "   Files Modified: $modifiedFiles" -ForegroundColor Green
Write-Host "   Total Replacements: $totalReplacements" -ForegroundColor Green
Write-Host "   Backups Created: $modifiedFiles" -ForegroundColor Cyan
Write-Host "`n💡 Next Steps:" -ForegroundColor Yellow
Write-Host "   1. Run: flutter analyze" -ForegroundColor White
Write-Host "   2. Fix any compilation errors" -ForegroundColor White
Write-Host "   3. Test on device_preview" -ForegroundColor White
Write-Host "   4. If satisfied, delete .backup files" -ForegroundColor White
Write-Host "`n✨ All done! Your app is now fully responsive! ✨`n" -ForegroundColor Green
