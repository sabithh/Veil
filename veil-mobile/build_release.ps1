# PowerShell script to build the release APK for Veil with code obfuscation.

Write-Host "Starting obfuscated release build for Veil..." -ForegroundColor Cyan

# The output folder for debug info, this should not be committed to version control.
$DebugInfoPath = "./debug_info"

# Make sure the directory exists
If (!(Test-Path $DebugInfoPath)) {
    New-Item -ItemType Directory -Force -Path $DebugInfoPath | Out-Null
}

# Run the build command
flutter build apk --release --obfuscate --split-debug-info=$DebugInfoPath

if ($LASTEXITCODE -eq 0) {
    Write-Host "Build successful! APK is located at build/app/outputs/flutter-apk/app-release.apk" -ForegroundColor Green
    Write-Host "Debug symbols are stored in $DebugInfoPath. KEEP THESE SAFE for crashlytics." -ForegroundColor Yellow
} else {
    Write-Host "Build failed with exit code $LASTEXITCODE" -ForegroundColor Red
}
