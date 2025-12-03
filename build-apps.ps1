# ============================================
# Multi-App Build & Submit Automation Script
# For Expo/React Native Apps
# ============================================
#
# Usage:
#   .\build-apps.ps1 -Platform android              # Build all apps for Android
#   .\build-apps.ps1 -Platform ios                  # Build all apps for iOS (interactive)
#   .\build-apps.ps1 -Platform both                 # Build for both platforms
#   .\build-apps.ps1 -Platform android -Submit      # Build and submit to Google Play
#   .\build-apps.ps1 -Apps "ChessBuddy,TempleBuddy" # Build specific apps only
#   .\build-apps.ps1 -UseVPS                        # Use VPS for Android builds
#
# ============================================

param(
    [ValidateSet("android", "ios", "both")]
    [string]$Platform = "android",

    [switch]$Submit,
    [switch]$UseVPS,
    [switch]$NonInteractive,
    [string]$Apps = "",
    [string]$VPSHost = "72.61.11.62",
    [string]$VPSUser = "root"
)

# ============================================
# Configuration - Add your apps here
# ============================================
$AllApps = @(
    @{
        Name = "ChessBuddy"
        Path = "C:\Users\pinas\SriOmInfotech\patelpurva989\SriOm\PurvaAI2025Projects\InProductionYay\ChessBuddy\app"
        AndroidPackage = "com.ilovechessbuddy.app"
        iOSBundle = "com.ilovechessbuddy.app"
    },
    @{
        Name = "ILoveStoryBuddy"
        Path = "C:\Users\pinas\SriOmInfotech\patelpurva989\SriOm\PurvaAI2025Projects\InProductionYay\ILoveStoryBuddy\app"
        AndroidPackage = "com.maharishiomsystems.ilovestorybuddy"
        iOSBundle = "com.maharishiomsystems.ilovestorybuddy"
    },
    @{
        Name = "TempleBuddy"
        Path = "C:\Users\pinas\SriOmInfotech\patelpurva989\SriOm\PurvaAI2025Projects\InProductionYay\TempleBuddy\app"
        AndroidPackage = "com.maharishiomsystems.templebuddy"
        iOSBundle = "com.maharishiomsystems.templebuddy"
    },
    @{
        Name = "ConvenienceHub"
        Path = "C:\Users\pinas\SriOmInfotech\patelpurva989\SriOm\PurvaAI2025Projects\ForProd\ConvenienceHub\app"
        AndroidPackage = "com.maharishiomsystems.conveniencehub"
        iOSBundle = "com.maharishiomsystems.conveniencehub"
    },
    @{
        Name = "LiquorPro"
        Path = "C:\Users\pinas\SriOmInfotech\patelpurva989\SriOm\PurvaAI2025Projects\ForProd\LiquorPro\app"
        AndroidPackage = "com.maharishiomsystems.liquorpro"
        iOSBundle = "com.maharishiomsystems.liquorpro"
    },
    @{
        Name = "AIDrawingBook"
        Path = "C:\Users\pinas\SriOmInfotech\patelpurva989\SriOm\PurvaAI2025Projects\ForProd\AIDrawingBook\app"
        AndroidPackage = "com.maharishiomsystems.aidrawingbook"
        iOSBundle = "com.maharishiomsystems.aidrawingbook"
    }
)

# Output directory for built APKs
$OutputDir = "C:\Users\pinas\SriOmInfotech\patelpurva989\SriOm\PurvaAI2025Projects\BuildOutput"
$LogDir = "$OutputDir\logs"
$Timestamp = Get-Date -Format "yyyy-MM-dd_HH-mm-ss"

# ============================================
# Helper Functions
# ============================================

function Write-ColorOutput {
    param([string]$Message, [string]$Color = "White")
    Write-Host $Message -ForegroundColor $Color
}

function Write-Header {
    param([string]$Title)
    Write-Host ""
    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Host "  $Title" -ForegroundColor Cyan
    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Host ""
}

function Write-AppHeader {
    param([string]$AppName, [string]$Platform)
    Write-Host ""
    Write-Host "----------------------------------------" -ForegroundColor Yellow
    Write-Host "  Building: $AppName ($Platform)" -ForegroundColor Yellow
    Write-Host "----------------------------------------" -ForegroundColor Yellow
}

function Initialize-Directories {
    if (-not (Test-Path $OutputDir)) {
        New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
    }
    if (-not (Test-Path $LogDir)) {
        New-Item -ItemType Directory -Path $LogDir -Force | Out-Null
    }

    # Create platform-specific output folders
    @("android", "ios") | ForEach-Object {
        $platformDir = "$OutputDir\$_"
        if (-not (Test-Path $platformDir)) {
            New-Item -ItemType Directory -Path $platformDir -Force | Out-Null
        }
    }
}

function Get-AppsToProcess {
    if ($Apps -ne "") {
        $selectedNames = $Apps -split ","
        return $AllApps | Where-Object { $selectedNames -contains $_.Name }
    }
    return $AllApps
}

# ============================================
# Android Build Functions
# ============================================

function Build-AndroidLocal {
    param([hashtable]$App)

    Write-AppHeader -AppName $App.Name -Platform "Android (Local)"

    $appPath = $App.Path
    $logFile = "$LogDir\$($App.Name)_android_$Timestamp.log"

    Push-Location $appPath
    try {
        # Install dependencies
        Write-ColorOutput "Installing dependencies..." "Gray"
        npm install 2>&1 | Tee-Object -FilePath $logFile -Append

        # Generate Android project
        Write-ColorOutput "Running expo prebuild..." "Gray"
        npx expo prebuild --platform android --clean --non-interactive 2>&1 | Tee-Object -FilePath $logFile -Append

        # Build APK
        Write-ColorOutput "Building release APK..." "Gray"
        Push-Location android
        .\gradlew assembleRelease 2>&1 | Tee-Object -FilePath $logFile -Append
        Pop-Location

        # Copy APK to output
        $apkSource = "$appPath\android\app\build\outputs\apk\release\app-release.apk"
        $apkDest = "$OutputDir\android\$($App.Name).apk"

        if (Test-Path $apkSource) {
            Copy-Item $apkSource $apkDest -Force
            Write-ColorOutput "APK saved to: $apkDest" "Green"
            return $true
        } else {
            Write-ColorOutput "APK not found at expected location" "Red"
            return $false
        }
    }
    catch {
        Write-ColorOutput "Build failed: $_" "Red"
        return $false
    }
    finally {
        Pop-Location
    }
}

function Build-AndroidEAS {
    param([hashtable]$App, [bool]$NonInteractive = $true)

    Write-AppHeader -AppName $App.Name -Platform "Android (EAS Cloud)"

    $appPath = $App.Path
    $logFile = "$LogDir\$($App.Name)_android_eas_$Timestamp.log"

    Push-Location $appPath
    try {
        $cmd = "eas build --platform android --profile production"
        if ($NonInteractive) {
            $cmd += " --non-interactive"
        }

        Write-ColorOutput "Running: $cmd" "Gray"
        Invoke-Expression $cmd 2>&1 | Tee-Object -FilePath $logFile -Append

        return $LASTEXITCODE -eq 0
    }
    catch {
        Write-ColorOutput "EAS build failed: $_" "Red"
        return $false
    }
    finally {
        Pop-Location
    }
}

function Build-AndroidVPS {
    param([hashtable]$App)

    Write-AppHeader -AppName $App.Name -Platform "Android (VPS)"

    $appPath = $App.Path
    $appName = $App.Name
    $zipFile = "$OutputDir\$appName-source.zip"

    Write-ColorOutput "Creating source ZIP (excluding node_modules, android, ios)..." "Gray"

    # Create ZIP excluding build artifacts
    Push-Location $appPath
    try {
        # Use PowerShell to create zip excluding large folders
        $excludeDirs = @("node_modules", "android", "ios", ".expo", ".git")
        $tempDir = "$env:TEMP\$appName-temp"

        if (Test-Path $tempDir) { Remove-Item $tempDir -Recurse -Force }
        New-Item -ItemType Directory -Path $tempDir -Force | Out-Null

        Get-ChildItem -Path . -Exclude $excludeDirs | Copy-Item -Destination $tempDir -Recurse -Force

        if (Test-Path $zipFile) { Remove-Item $zipFile -Force }
        Compress-Archive -Path "$tempDir\*" -DestinationPath $zipFile -Force

        Remove-Item $tempDir -Recurse -Force

        Write-ColorOutput "ZIP created: $zipFile" "Green"
    }
    finally {
        Pop-Location
    }

    # Upload to VPS and build
    Write-ColorOutput "Uploading to VPS and building..." "Gray"
    Write-ColorOutput "You can use WinSCP to upload $zipFile to $VPSHost:/root/projects/" "Yellow"
    Write-ColorOutput "Then run on VPS: cd /root/projects && unzip $appName-source.zip -d $appName && ~/build-android.sh /root/projects/$appName" "Yellow"

    return $true
}

# ============================================
# iOS Build Functions
# ============================================

function Build-iOSEAS {
    param([hashtable]$App, [bool]$NonInteractive = $false)

    Write-AppHeader -AppName $App.Name -Platform "iOS (EAS Cloud)"

    $appPath = $App.Path
    $logFile = "$LogDir\$($App.Name)_ios_eas_$Timestamp.log"

    Push-Location $appPath
    try {
        $cmd = "eas build --platform ios --profile production"

        # iOS typically needs interactive mode for first-time credential setup
        if ($NonInteractive) {
            $cmd += " --non-interactive"
            Write-ColorOutput "WARNING: iOS builds may fail in non-interactive mode if credentials aren't set up" "Yellow"
        } else {
            Write-ColorOutput "Running in INTERACTIVE mode - you'll need to enter Apple credentials" "Yellow"
        }

        Write-ColorOutput "Running: $cmd" "Gray"
        Invoke-Expression $cmd 2>&1 | Tee-Object -FilePath $logFile -Append

        return $LASTEXITCODE -eq 0
    }
    catch {
        Write-ColorOutput "EAS iOS build failed: $_" "Red"
        return $false
    }
    finally {
        Pop-Location
    }
}

# ============================================
# Submit Functions
# ============================================

function Submit-ToGooglePlay {
    param([hashtable]$App)

    Write-ColorOutput "Submitting $($App.Name) to Google Play..." "Cyan"

    $appPath = $App.Path
    Push-Location $appPath
    try {
        eas submit --platform android --profile production --non-interactive 2>&1
        return $LASTEXITCODE -eq 0
    }
    catch {
        Write-ColorOutput "Google Play submission failed: $_" "Red"
        return $false
    }
    finally {
        Pop-Location
    }
}

function Submit-ToAppStore {
    param([hashtable]$App)

    Write-ColorOutput "Submitting $($App.Name) to App Store..." "Cyan"

    $appPath = $App.Path
    Push-Location $appPath
    try {
        # App Store submission typically needs some interactive input
        eas submit --platform ios --profile production 2>&1
        return $LASTEXITCODE -eq 0
    }
    catch {
        Write-ColorOutput "App Store submission failed: $_" "Red"
        return $false
    }
    finally {
        Pop-Location
    }
}

# ============================================
# Main Execution
# ============================================

Write-Header "Multi-App Build Automation"
Write-ColorOutput "Platform: $Platform" "White"
Write-ColorOutput "Submit after build: $Submit" "White"
Write-ColorOutput "Use VPS for Android: $UseVPS" "White"
Write-ColorOutput "Non-interactive mode: $NonInteractive" "White"
Write-Host ""

# Initialize
Initialize-Directories

# Get apps to process
$appsToProcess = Get-AppsToProcess
Write-ColorOutput "Apps to process: $($appsToProcess.Count)" "White"
$appsToProcess | ForEach-Object { Write-ColorOutput "  - $($_.Name)" "Gray" }

# Results tracking
$results = @{
    AndroidSuccess = @()
    AndroidFailed = @()
    iOSSuccess = @()
    iOSFailed = @()
}

# Process each app
foreach ($app in $appsToProcess) {

    # Android builds
    if ($Platform -eq "android" -or $Platform -eq "both") {
        if ($UseVPS) {
            $success = Build-AndroidVPS -App $app
        } else {
            $success = Build-AndroidEAS -App $app -NonInteractive $true
        }

        if ($success) {
            $results.AndroidSuccess += $app.Name
            if ($Submit) {
                Submit-ToGooglePlay -App $app
            }
        } else {
            $results.AndroidFailed += $app.Name
        }
    }

    # iOS builds
    if ($Platform -eq "ios" -or $Platform -eq "both") {
        # iOS needs interactive mode unless explicitly set to non-interactive
        $iosNonInteractive = $NonInteractive
        $success = Build-iOSEAS -App $app -NonInteractive $iosNonInteractive

        if ($success) {
            $results.iOSSuccess += $app.Name
            if ($Submit) {
                Submit-ToAppStore -App $app
            }
        } else {
            $results.iOSFailed += $app.Name
        }
    }
}

# Summary
Write-Header "Build Summary"

if ($Platform -eq "android" -or $Platform -eq "both") {
    Write-ColorOutput "Android Successful: $($results.AndroidSuccess.Count)" "Green"
    $results.AndroidSuccess | ForEach-Object { Write-ColorOutput "  - $_" "Green" }

    if ($results.AndroidFailed.Count -gt 0) {
        Write-ColorOutput "Android Failed: $($results.AndroidFailed.Count)" "Red"
        $results.AndroidFailed | ForEach-Object { Write-ColorOutput "  - $_" "Red" }
    }
}

if ($Platform -eq "ios" -or $Platform -eq "both") {
    Write-ColorOutput "iOS Successful: $($results.iOSSuccess.Count)" "Green"
    $results.iOSSuccess | ForEach-Object { Write-ColorOutput "  - $_" "Green" }

    if ($results.iOSFailed.Count -gt 0) {
        Write-ColorOutput "iOS Failed: $($results.iOSFailed.Count)" "Red"
        $results.iOSFailed | ForEach-Object { Write-ColorOutput "  - $_" "Red" }
    }
}

Write-Host ""
Write-ColorOutput "Output directory: $OutputDir" "Cyan"
Write-ColorOutput "Logs directory: $LogDir" "Cyan"
Write-Host ""
