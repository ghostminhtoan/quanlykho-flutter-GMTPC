param(
    [string]$Owner = "ghostminhtoan",
    [string]$Repo = "quanlykho-flutter-GMTPC",
    [string]$Tag = "beta-flutter",
    [string]$ReleaseTitle = "beta flutter"
)

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $scriptDir) { $scriptDir = (Get-Location).Path }
$publishDir = Join-Path $scriptDir "publish"

$exePath = Join-Path $publishDir "QuanLyKho.Flutter.exe"
$apkPath = Join-Path $publishDir "QuanLyKho.Flutter.apk"
$filesToUpload = @()
if (Test-Path $exePath) { $filesToUpload += $exePath }
if (Test-Path $apkPath) { $filesToUpload += $apkPath }

if ($filesToUpload.Count -eq 0) {
    throw "Khong tim thay QuanLyKho.Flutter.exe hoac QuanLyKho.Flutter.apk trong $publishDir"
}

$token = $env:GITHUB_TOKEN
$prevEap = $ErrorActionPreference
$ErrorActionPreference = "Continue"
if (-not $token -and (Get-Command gh -ErrorAction SilentlyContinue)) {
    $token = (& gh auth token 2>$null | Out-String).Trim()
}
if (-not $token) {
    $credOut = @("protocol=https", "host=github.com", "") | & git credential fill 2>$null
    $tokenLine = ($credOut | Where-Object { $_ -like "password=*" } | Select-Object -First 1)
    if ($tokenLine) { $token = $tokenLine.Substring(9).Trim() }
}
$ErrorActionPreference = $prevEap
if (-not $token) { throw "Khong tim thay GitHub token (ca GITHUB_TOKEN lan git credential manager)." }

$headers = @{
    Authorization = "Bearer $token"
    Accept = "application/vnd.github+json"
    "User-Agent" = "QuanLyKho-Flutter-Uploader/1.0"
}

function Get-OrCreateRelease {
    param([string]$RelTag, [string]$RelTitle, [string]$RelBody)
    try {
        return Invoke-RestMethod -Method Get -Uri "https://api.github.com/repos/$Owner/$Repo/releases/tags/$RelTag" -Headers $headers
    } catch {
        $body = @{
            tag_name = $RelTag
            target_commitish = "main"
            name = $RelTitle
            body = $RelBody
            draft = $false
            prerelease = $true
        } | ConvertTo-Json
        return Invoke-RestMethod -Method Post -Uri "https://api.github.com/repos/$Owner/$Repo/releases" -Headers $headers -Body $body -ContentType "application/json"
    }
}

function Upload-ReleaseAssetEdge {
    param([int64]$ReleaseId, [string]$FilePath)
    $name = [System.IO.Path]::GetFileName($FilePath)
    $existingAssets = Invoke-RestMethod -Method Get -Uri "https://api.github.com/repos/$Owner/$Repo/releases/$ReleaseId/assets" -Headers $headers

    $backupName = "zbackup.$name"
    $oldBackup = $existingAssets | Where-Object { $_.name -eq $backupName }
    if ($oldBackup) {
        Invoke-RestMethod -Method Delete -Uri "https://api.github.com/repos/$Owner/$Repo/releases/assets/$($oldBackup.id)" -Headers $headers | Out-Null
    }
    $current = $existingAssets | Where-Object { $_.name -eq $name }
    if ($current) {
        $renameBody = @{ name = $backupName } | ConvertTo-Json
        Invoke-RestMethod -Method Patch -Uri "https://api.github.com/repos/$Owner/$Repo/releases/assets/$($current.id)" -Headers $headers -Body $renameBody -ContentType "application/json" | Out-Null
        Write-Host "  [BACKUP] $name -> $backupName" -ForegroundColor Yellow
    }

    $uploadUrl = "https://uploads.github.com/repos/$Owner/$Repo/releases/$ReleaseId/assets?name=$([uri]::EscapeDataString($name))"
    $sizeMB = [math]::Round((Get-Item $FilePath).Length / 1MB, 2)

    # Speed Guard: <= 7 Mbps (875,000 B/s) trong 10 giay -> huy va retry toi da 20 lan
    $maxRetries = 20
    $uploaded = $false
    for ($attempt = 1; $attempt -le $maxRetries; $attempt++) {
        Write-Host "  [UPLOAD EDGE S3 - Lan $attempt/$maxRetries] $name ($sizeMB MB)..." -ForegroundColor Cyan
        & curl.exe --fail -sS -X POST `
            --speed-limit 875000 --speed-time 10 `
            -H "Authorization: Bearer $token" `
            -H "Accept: application/vnd.github+json" `
            -H "Content-Type: application/octet-stream" `
            --data-binary "@$FilePath" `
            "$uploadUrl" | Out-Null
        if ($LASTEXITCODE -eq 0) {
            $uploaded = $true
            break
        }
        Write-Host "  [RETRY] Toc do <= 7 Mbps trong 10s hoac loi ket noi (exit $LASTEXITCODE). Thu lai..." -ForegroundColor Yellow
        Start-Sleep -Seconds 2
    }

    if (-not $uploaded) {
        throw "Upload that bai sau $maxRetries lan thu cho $name"
    }
    Write-Host "  [DONE] Uploaded $name" -ForegroundColor Green
}

$betaRelease = Get-OrCreateRelease -RelTag $Tag -RelTitle $ReleaseTitle -RelBody "Ban Beta Flutter tu dong cho Quan Ly Kho (Windows Standalone EXE & Android APK)."
Write-Host "[OK] Release ID: $($betaRelease.id) ($($betaRelease.name))" -ForegroundColor Cyan

foreach ($filePath in $filesToUpload) {
    Upload-ReleaseAssetEdge -ReleaseId $betaRelease.id -FilePath $filePath
}

Write-Host "UPLOAD BETA FLUTTER THANH CONG!" -ForegroundColor Green
