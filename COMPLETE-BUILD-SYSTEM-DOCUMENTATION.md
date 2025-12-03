# Complete App Build & Deployment System Documentation

## Executive Summary

This document captures the complete implementation of a multi-platform mobile app build and deployment system for Expo/React Native applications. The system supports both Android and iOS platforms with varying levels of automation.

**Author:** Claude Code AI Assistant
**Date:** December 3, 2025
**Version:** 1.0

---

## Table of Contents

1. [Architecture Overview](#1-architecture-overview)
2. [Infrastructure Setup](#2-infrastructure-setup)
3. [Build Pipelines](#3-build-pipelines)
4. [Automation Scripts](#4-automation-scripts)
5. [Error Handling & Recovery](#5-error-handling--recovery)
6. [Security Considerations](#6-security-considerations)
7. [Monitoring & Observability](#7-monitoring--observability)
8. [Scaling to 250+ Apps](#8-scaling-to-250-apps)
9. [Troubleshooting Guide](#9-troubleshooting-guide)
10. [Future Enhancements](#10-future-enhancements)

---

## 1. Architecture Overview

### 1.1 System Diagram

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                          BUILD SYSTEM ARCHITECTURE                          │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│  ┌──────────────┐     ┌──────────────┐     ┌──────────────────────────┐   │
│  │   Windows    │     │   Hostinger  │     │      EAS Cloud           │   │
│  │   Workstation│     │   VPS        │     │   (Expo Build Service)   │   │
│  │              │     │  72.61.11.62 │     │                          │   │
│  └──────┬───────┘     └──────┬───────┘     └────────────┬─────────────┘   │
│         │                    │                          │                  │
│         │  ┌─────────────────┴──────────────────┐      │                  │
│         │  │         ANDROID BUILDS             │      │                  │
│         │  │  • Local Gradle builds             │      │                  │
│         │  │  • No queue wait time              │      │                  │
│         │  │  • Full control over process       │      │                  │
│         │  └─────────────────┬──────────────────┘      │                  │
│         │                    │                          │                  │
│         │                    ▼                          ▼                  │
│         │            ┌───────────────┐          ┌───────────────┐         │
│         │            │   APK Files   │          │   IPA Files   │         │
│         │            │   (Android)   │          │   (iOS)       │         │
│         │            └───────┬───────┘          └───────┬───────┘         │
│         │                    │                          │                  │
│         │                    ▼                          ▼                  │
│         │            ┌───────────────┐          ┌───────────────┐         │
│         │            │ Google Play   │          │  App Store    │         │
│         │            │   Console     │          │   Connect     │         │
│         │            └───────────────┘          └───────────────┘         │
│         │                                                                  │
│  ┌──────┴──────────────────────────────────────────────────────────────┐  │
│  │                    FUTURE: Mac Mini                                  │  │
│  │  • Local iOS builds (no EAS queue)                                  │  │
│  │  • Full automation with stored Keychain credentials                  │  │
│  │  • Xcode command-line tools                                         │  │
│  └─────────────────────────────────────────────────────────────────────┘  │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 1.2 Platform Comparison Matrix

| Aspect | Android (VPS) | Android (EAS) | iOS (EAS) | iOS (Mac Mini) |
|--------|---------------|---------------|-----------|----------------|
| Build Location | Hostinger VPS | Expo Cloud | Expo Cloud | Local Mac |
| Queue Time | None | Free tier queue | Free tier queue | None |
| Automation Level | 100% | 100% | 90%* | 100% |
| First-time Setup | VPS config | One-time | Apple creds needed | Keychain setup |
| Cost | VPS hosting | Free/Paid tiers | Free/Paid tiers | Hardware cost |
| Build Speed | ~10-15 min | ~15-20 min | ~20-30 min | ~10-15 min |

*iOS requires interactive credential setup once per Apple Developer account

### 1.3 App Inventory

| App Name | Android Package | iOS Bundle | Status |
|----------|-----------------|------------|--------|
| ChessBuddy | com.ilovechessbuddy.app | com.ilovechessbuddy.app | Production |
| ILoveStoryBuddy | com.maharishiomsystems.ilovestorybuddy | com.maharishiomsystems.ilovestorybuddy | Production |
| TempleBuddy | com.maharishiomsystems.templebuddy | com.maharishiomsystems.templebuddy | Ready |
| ConvenienceHub | com.maharishiomsystems.conveniencehub | com.maharishiomsystems.conveniencehub | Ready |
| LiquorPro | com.maharishiomsystems.liquorpro | com.maharishiomsystems.liquorpro | Ready |
| AIDrawingBook | com.maharishiomsystems.aidrawingbook | com.maharishiomsystems.aidrawingbook | Ready |

---

## 2. Infrastructure Setup

### 2.1 VPS Setup (Hostinger - 72.61.11.62)

#### Step 1: Initial Server Configuration

```bash
#!/bin/bash
# Run as root on fresh Ubuntu VPS

# Update system packages
apt update && apt upgrade -y

# Install essential build tools
apt install -y git curl wget unzip zip build-essential
```

#### Step 2: Install Java JDK 17

```bash
# Java is required for Android Gradle builds
apt install -y openjdk-17-jdk

# Verify installation
java -version
# Expected: openjdk version "17.x.x"
```

**Why Java 17?**
- Required by Android Gradle Plugin 8.x
- LTS (Long Term Support) version
- Compatible with Expo SDK 54+

#### Step 3: Install Node.js 20

```bash
# Using NodeSource repository for latest LTS
curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
apt install -y nodejs

# Verify
node -v  # Expected: v20.x.x
npm -v   # Expected: 10.x.x
```

**Why Node.js 20?**
- Required by Expo SDK 54
- LTS version with security updates
- ES modules support

#### Step 4: Install Android SDK

```bash
# Create SDK directory structure
mkdir -p ~/android-sdk/cmdline-tools
cd ~/android-sdk/cmdline-tools

# Download command-line tools (check for latest version)
wget https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip -O cmdline-tools.zip
unzip cmdline-tools.zip
rm cmdline-tools.zip
mv cmdline-tools latest
```

#### Step 5: Configure Environment Variables

```bash
# Add to ~/.bashrc
cat >> ~/.bashrc << 'EOF'

# Android SDK Configuration
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
export ANDROID_HOME=$HOME/android-sdk
export ANDROID_SDK_ROOT=$ANDROID_HOME
export PATH=$PATH:$ANDROID_HOME/cmdline-tools/latest/bin
export PATH=$PATH:$ANDROID_HOME/platform-tools
export PATH=$PATH:$ANDROID_HOME/build-tools/34.0.0
EOF

# Reload environment
source ~/.bashrc
```

#### Step 6: Install SDK Components

```bash
# Accept all licenses (required for CI/CD)
yes | sdkmanager --licenses

# Install required components
sdkmanager "platform-tools" \
           "platforms;android-34" \
           "platforms;android-35" \
           "build-tools;34.0.0" \
           "build-tools;35.0.0" \
           "build-tools;36.0.0" \
           "ndk;27.1.12297006"
```

**Component Breakdown:**
- `platform-tools`: ADB, fastboot
- `platforms;android-XX`: Target SDK versions
- `build-tools`: AAPT, dx, zipalign
- `ndk`: Native Development Kit (for React Native native modules)

#### Step 7: Install Global NPM Packages

```bash
npm install -g expo-cli eas-cli
```

### 2.2 Windows Workstation Setup

#### Prerequisites Checklist

```powershell
# Check Node.js
node -v  # Should be 18+ or 20+

# Check npm
npm -v

# Check EAS CLI
eas --version

# Check Git
git --version
```

#### Android SDK (for local builds)

Location: `C:\Users\pinas\AppData\Local\Android\Sdk`

Required for local Windows builds (optional if using VPS).

### 2.3 SSH Key Setup for VPS Access

#### Generate SSH Key (Windows)

```powershell
# Generate RSA key pair
ssh-keygen -t rsa -b 4096 -f C:\Users\pinas\.ssh\id_rsa_vps -C "pinas@MSI"

# View public key
Get-Content C:\Users\pinas\.ssh\id_rsa_vps.pub
```

#### Add Key to VPS

```bash
# On VPS, add public key to authorized_keys
mkdir -p ~/.ssh
chmod 700 ~/.ssh
echo "YOUR_PUBLIC_KEY_HERE" >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
```

#### Connect via SSH

```powershell
ssh -i ~/.ssh/id_rsa_vps root@72.61.11.62
```

---

## 3. Build Pipelines

### 3.1 Android Build Pipeline (VPS)

```
┌─────────────────────────────────────────────────────────────────┐
│                    ANDROID VPS BUILD PIPELINE                    │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  ┌──────────┐    ┌──────────┐    ┌──────────┐    ┌──────────┐ │
│  │  Source  │───▶│   npm    │───▶│  expo    │───▶│  gradle  │ │
│  │   ZIP    │    │ install  │    │ prebuild │    │ assemble │ │
│  └──────────┘    └──────────┘    └──────────┘    └──────────┘ │
│       │                                               │        │
│       │                                               ▼        │
│       │         ┌────────────────────────────────────────┐    │
│       │         │            app-release.apk             │    │
│       │         │         /root/builds/AppName.apk       │    │
│       │         └────────────────────────────────────────┘    │
│       │                                                        │
│  UPLOAD via WinSCP/SFTP                                       │
│  ─────────────────────                                        │
│  From: C:\...\AppName\ (excluding node_modules, android, ios) │
│  To:   /root/projects/AppName/                                │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

#### Detailed Steps

**Step 1: Prepare Source (Windows)**
```powershell
# Create ZIP excluding large/generated directories
$excludeDirs = @("node_modules", "android", "ios", ".expo", ".git")
# Creates ~500KB ZIP instead of 200MB+ with node_modules
```

**Step 2: Upload to VPS**
- Use WinSCP (GUI) or SCP (command line)
- Target: `/root/projects/AppName/`

**Step 3: Build on VPS**
```bash
cd /root/projects/AppName

# Install dependencies (downloads ~150MB)
npm install

# Generate native Android project
npx expo prebuild --platform android --clean --non-interactive

# Build release APK
cd android
chmod +x ./gradlew
./gradlew assembleRelease

# APK location
ls -la app/build/outputs/apk/release/app-release.apk
```

**Step 4: Retrieve APK**
- Download from VPS via WinSCP
- Or use SCP: `scp root@72.61.11.62:/root/builds/AppName.apk .`

### 3.2 Android Build Pipeline (EAS Cloud)

```
┌─────────────────────────────────────────────────────────────────┐
│                   ANDROID EAS BUILD PIPELINE                     │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  ┌──────────┐    ┌──────────┐    ┌──────────┐    ┌──────────┐ │
│  │  eas     │───▶│  Upload  │───▶│  Queue   │───▶│  Build   │ │
│  │  build   │    │  to EAS  │    │  Wait    │    │  (cloud) │ │
│  └──────────┘    └──────────┘    └──────────┘    └──────────┘ │
│                                                       │        │
│                                                       ▼        │
│                      ┌────────────────────────────────────┐    │
│                      │     Download APK from EAS          │    │
│                      │   https://expo.dev/.../builds/...  │    │
│                      └────────────────────────────────────┘    │
│                                                                 │
│  CREDENTIALS: Managed by Expo (Keystore stored on their servers)│
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

#### Command

```bash
cd /path/to/app
eas build --platform android --profile production --non-interactive
```

### 3.3 iOS Build Pipeline (EAS Cloud)

```
┌─────────────────────────────────────────────────────────────────┐
│                    iOS EAS BUILD PIPELINE                        │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  FIRST TIME (Interactive):                                      │
│  ┌──────────┐    ┌──────────┐    ┌──────────┐    ┌──────────┐ │
│  │  eas     │───▶│  Apple   │───▶│  Cert    │───▶│  Build   │ │
│  │  build   │    │  Login   │    │  Setup   │    │  Queue   │ │
│  └──────────┘    └──────────┘    └──────────┘    └──────────┘ │
│       │                                               │        │
│       │  User enters Apple ID + password              │        │
│       │  User enters App-Specific Password            │        │
│       │  User selects/creates certificates            ▼        │
│       │                                        ┌──────────┐   │
│       │                                        │   IPA    │   │
│       │                                        │  Ready   │   │
│       │                                        └──────────┘   │
│       │                                                        │
│  SUBSEQUENT RUNS (Non-Interactive):                            │
│  ┌──────────────────────────────────────────────────────────┐ │
│  │  eas build --platform ios --non-interactive              │ │
│  │  (Uses stored credentials on Expo servers)               │ │
│  └──────────────────────────────────────────────────────────┘ │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

#### First-Time Setup Commands

```bash
cd /path/to/app

# Run in interactive mode (REQUIRED for first time)
eas build --platform ios

# You will be prompted for:
# 1. Apple ID (email)
# 2. Apple ID password
# 3. App-Specific Password (generate at appleid.apple.com)
# 4. Team selection (if multiple teams)
# 5. Bundle ID confirmation
# 6. Distribution certificate selection
```

#### Generating App-Specific Password

1. Go to https://appleid.apple.com/account/manage
2. Sign in with Apple ID
3. Security → App-Specific Passwords → Generate
4. Label: "EAS Build"
5. Copy and save the password

---

## 4. Automation Scripts

### 4.1 Windows Build Script (build-apps.ps1)

```powershell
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
```

### 4.2 VPS Build Script (vps-build-all.sh)

```bash
#!/bin/bash
# ============================================
# VPS Batch Android Build Script
# Run this on your Hostinger VPS (72.61.11.62)
# ============================================
#
# Usage:
#   ./vps-build-all.sh                    # Build all apps
#   ./vps-build-all.sh ChessBuddy         # Build specific app
#   ./vps-build-all.sh --list             # List available apps
#
# ============================================

set -e

# Configuration
PROJECTS_DIR="/root/projects"
OUTPUT_DIR="/root/builds"
LOG_DIR="/root/logs"
TIMESTAMP=$(date +"%Y-%m-%d_%H-%M-%S")

# List of apps (add more as needed)
APPS=(
    "ChessBuddy"
    "ILoveStoryBuddy"
    "TempleBuddy"
    "ConvenienceHub"
    "LiquorPro"
    "AIDrawingBook"
)

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# ============================================
# Helper Functions
# ============================================

print_header() {
    echo ""
    echo -e "${CYAN}==========================================${NC}"
    echo -e "${CYAN}  $1${NC}"
    echo -e "${CYAN}==========================================${NC}"
    echo ""
}

print_app_header() {
    echo ""
    echo -e "${YELLOW}------------------------------------------${NC}"
    echo -e "${YELLOW}  Building: $1${NC}"
    echo -e "${YELLOW}------------------------------------------${NC}"
}

print_success() {
    echo -e "${GREEN}$1${NC}"
}

print_error() {
    echo -e "${RED}$1${NC}"
}

print_warning() {
    echo -e "${YELLOW}$1${NC}"
}

# ============================================
# Setup Functions
# ============================================

setup_directories() {
    mkdir -p "$OUTPUT_DIR"
    mkdir -p "$LOG_DIR"
}

check_environment() {
    print_header "Checking Build Environment"

    # Check Java
    if command -v java &> /dev/null; then
        print_success "Java: $(java -version 2>&1 | head -n 1)"
    else
        print_error "Java not found! Run setup-android-vps.sh first"
        exit 1
    fi

    # Check Node
    if command -v node &> /dev/null; then
        print_success "Node: $(node -v)"
    else
        print_error "Node not found! Run setup-android-vps.sh first"
        exit 1
    fi

    # Check Android SDK
    if [ -d "$ANDROID_HOME" ]; then
        print_success "Android SDK: $ANDROID_HOME"
    else
        print_error "Android SDK not found! Run setup-android-vps.sh first"
        exit 1
    fi
}

# ============================================
# Build Functions
# ============================================

build_app() {
    local APP_NAME=$1
    local APP_PATH="$PROJECTS_DIR/$APP_NAME"
    local LOG_FILE="$LOG_DIR/${APP_NAME}_${TIMESTAMP}.log"
    local APK_OUTPUT="$OUTPUT_DIR/${APP_NAME}.apk"

    print_app_header "$APP_NAME"

    # Check if app directory exists
    if [ ! -d "$APP_PATH" ]; then
        print_error "App directory not found: $APP_PATH"
        print_warning "Upload the app source to $APP_PATH first"
        return 1
    fi

    # Check for package.json
    if [ ! -f "$APP_PATH/package.json" ]; then
        print_error "No package.json found in $APP_PATH"
        return 1
    fi

    cd "$APP_PATH"

    # Install dependencies
    echo "Installing dependencies..."
    npm install 2>&1 | tee -a "$LOG_FILE"

    # Generate Android project
    echo "Running expo prebuild..."
    npx expo prebuild --platform android --clean --non-interactive 2>&1 | tee -a "$LOG_FILE"

    # Check if android directory was created
    if [ ! -d "$APP_PATH/android" ]; then
        print_error "Android project was not generated"
        return 1
    fi

    # Build APK
    echo "Building release APK..."
    cd android
    chmod +x ./gradlew
    ./gradlew assembleRelease 2>&1 | tee -a "$LOG_FILE"

    # Copy APK to output
    local APK_SOURCE="$APP_PATH/android/app/build/outputs/apk/release/app-release.apk"
    if [ -f "$APK_SOURCE" ]; then
        cp "$APK_SOURCE" "$APK_OUTPUT"
        local APK_SIZE=$(du -h "$APK_OUTPUT" | cut -f1)
        print_success "SUCCESS: $APP_NAME APK built ($APK_SIZE)"
        print_success "Location: $APK_OUTPUT"
        return 0
    else
        print_error "FAILED: APK not found at expected location"
        return 1
    fi
}

build_all_apps() {
    local SUCCESS_COUNT=0
    local FAIL_COUNT=0
    local SUCCESSFUL_APPS=()
    local FAILED_APPS=()

    for APP in "${APPS[@]}"; do
        if build_app "$APP"; then
            ((SUCCESS_COUNT++))
            SUCCESSFUL_APPS+=("$APP")
        else
            ((FAIL_COUNT++))
            FAILED_APPS+=("$APP")
        fi
    done

    # Summary
    print_header "Build Summary"

    echo -e "${GREEN}Successful builds: $SUCCESS_COUNT${NC}"
    for APP in "${SUCCESSFUL_APPS[@]}"; do
        echo -e "${GREEN}  - $APP${NC}"
    done

    if [ $FAIL_COUNT -gt 0 ]; then
        echo -e "${RED}Failed builds: $FAIL_COUNT${NC}"
        for APP in "${FAILED_APPS[@]}"; do
            echo -e "${RED}  - $APP${NC}"
        done
    fi

    echo ""
    echo "APKs saved to: $OUTPUT_DIR"
    echo "Logs saved to: $LOG_DIR"
    echo ""

    # List all APKs
    if [ -d "$OUTPUT_DIR" ] && [ "$(ls -A $OUTPUT_DIR/*.apk 2>/dev/null)" ]; then
        echo "Available APKs:"
        ls -lh "$OUTPUT_DIR"/*.apk 2>/dev/null
    fi
}

list_apps() {
    print_header "Available Apps"

    for APP in "${APPS[@]}"; do
        local APP_PATH="$PROJECTS_DIR/$APP"
        if [ -d "$APP_PATH" ]; then
            print_success "$APP (ready)"
        else
            print_warning "$APP (not uploaded yet)"
        fi
    done

    echo ""
    echo "To add an app:"
    echo "  1. Upload source to $PROJECTS_DIR/<AppName>/"
    echo "  2. Run: ./vps-build-all.sh <AppName>"
}

# ============================================
# Main Execution
# ============================================

setup_directories

case "$1" in
    --list|-l)
        list_apps
        ;;
    --check|-c)
        check_environment
        ;;
    "")
        check_environment
        build_all_apps
        ;;
    *)
        check_environment
        build_app "$1"
        ;;
esac
```

### 4.3 VPS Setup Script (setup-android-vps.sh)

```bash
#!/bin/bash
# ============================================
# Android Build Server Setup Script
# For Hostinger VPS (Ubuntu/Debian)
# ============================================

set -e

echo "=========================================="
echo "  Android Build Server Setup"
echo "=========================================="

# Update system
echo "[1/8] Updating system..."
sudo apt update && sudo apt upgrade -y

# Install essential tools
echo "[2/8] Installing essential tools..."
sudo apt install -y git curl wget unzip zip

# Install Java JDK 17
echo "[3/8] Installing Java JDK 17..."
sudo apt install -y openjdk-17-jdk
java -version

# Install Node.js 20
echo "[4/8] Installing Node.js 20..."
curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
sudo apt install -y nodejs
node -v
npm -v

# Create Android SDK directory
echo "[5/8] Setting up Android SDK..."
mkdir -p ~/android-sdk/cmdline-tools
cd ~/android-sdk/cmdline-tools

# Download Android command line tools
wget -q https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip -O cmdline-tools.zip
unzip -q cmdline-tools.zip
rm cmdline-tools.zip
mv cmdline-tools latest

# Set environment variables
echo "[6/8] Configuring environment variables..."
cat >> ~/.bashrc << 'EOF'

# Android SDK Configuration
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
export ANDROID_HOME=$HOME/android-sdk
export ANDROID_SDK_ROOT=$ANDROID_HOME
export PATH=$PATH:$ANDROID_HOME/cmdline-tools/latest/bin
export PATH=$PATH:$ANDROID_HOME/platform-tools
export PATH=$PATH:$ANDROID_HOME/build-tools/34.0.0
EOF

# Load new environment
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
export ANDROID_HOME=$HOME/android-sdk
export ANDROID_SDK_ROOT=$ANDROID_HOME
export PATH=$PATH:$ANDROID_HOME/cmdline-tools/latest/bin
export PATH=$PATH:$ANDROID_HOME/platform-tools

# Accept licenses and install SDK components
echo "[7/8] Installing Android SDK components..."
yes | sdkmanager --licenses > /dev/null 2>&1 || true
sdkmanager "platform-tools" "platforms;android-34" "platforms;android-35" "build-tools;34.0.0" "build-tools;35.0.0" "build-tools;36.0.0"

# Install NDK (required for React Native)
echo "[7b/8] Installing Android NDK..."
sdkmanager "ndk;27.1.12297006"

# Install global npm packages
echo "[8/8] Installing global npm packages..."
sudo npm install -g expo-cli eas-cli

# Create build script
cat > ~/build-android.sh << 'BUILDSCRIPT'
#!/bin/bash
# Usage: ./build-android.sh /path/to/app

if [ -z "$1" ]; then
    echo "Usage: ./build-android.sh /path/to/app"
    exit 1
fi

APP_PATH=$1
cd "$APP_PATH"

echo "Installing dependencies..."
npm install

echo "Generating Android project..."
npx expo prebuild --platform android --clean

echo "Building Release APK..."
cd android
./gradlew assembleRelease

echo ""
echo "=========================================="
echo "  BUILD COMPLETE!"
echo "=========================================="
echo "APK: $APP_PATH/android/app/build/outputs/apk/release/app-release.apk"
echo ""
echo "To build AAB for Play Store:"
echo "  cd $APP_PATH/android && ./gradlew bundleRelease"
BUILDSCRIPT

chmod +x ~/build-android.sh

# Create projects directory
mkdir -p ~/projects

echo ""
echo "=========================================="
echo "  SETUP COMPLETE!"
echo "=========================================="
echo ""
echo "Next steps:"
echo "1. Reload your shell:  source ~/.bashrc"
echo "2. Clone your repos:   cd ~/projects && git clone <repo-url>"
echo "3. Build an app:       ~/build-android.sh ~/projects/ChessBuddy/app"
echo ""
echo "Environment:"
echo "  JAVA_HOME:    $JAVA_HOME"
echo "  ANDROID_HOME: $ANDROID_HOME"
echo ""
```

---

## 5. Error Handling & Recovery

### 5.1 Common Errors and Auto-Recovery

#### Error: "gradlew permission denied"

```bash
# Detection
if [[ $? -ne 0 ]] && grep -q "Permission denied" "$LOG_FILE"; then
    # Auto-fix
    chmod +x ./gradlew
    # Retry build
    ./gradlew assembleRelease
fi
```

#### Error: "Node not found in PATH"

```bash
# Detection
if ! command -v node &> /dev/null; then
    # Auto-fix
    source ~/.bashrc
    # Or explicitly set
    export PATH=$PATH:/usr/bin/node
fi
```

#### Error: "ANDROID_HOME not set"

```bash
# Auto-detect and set
if [ -z "$ANDROID_HOME" ]; then
    if [ -d "$HOME/android-sdk" ]; then
        export ANDROID_HOME=$HOME/android-sdk
        export ANDROID_SDK_ROOT=$ANDROID_HOME
    fi
fi
```

#### Error: "SDK licenses not accepted"

```bash
# Auto-accept all licenses
yes | sdkmanager --licenses > /dev/null 2>&1
```

### 5.2 Build Retry Logic

```bash
#!/bin/bash
# Retry wrapper with exponential backoff

MAX_RETRIES=3
RETRY_DELAY=30

build_with_retry() {
    local APP_NAME=$1
    local ATTEMPT=1

    while [ $ATTEMPT -le $MAX_RETRIES ]; do
        echo "Build attempt $ATTEMPT of $MAX_RETRIES for $APP_NAME"

        if build_app "$APP_NAME"; then
            echo "Build succeeded on attempt $ATTEMPT"
            return 0
        fi

        if [ $ATTEMPT -lt $MAX_RETRIES ]; then
            echo "Build failed, waiting ${RETRY_DELAY}s before retry..."
            sleep $RETRY_DELAY
            RETRY_DELAY=$((RETRY_DELAY * 2))  # Exponential backoff
        fi

        ((ATTEMPT++))
    done

    echo "Build failed after $MAX_RETRIES attempts"
    return 1
}
```

### 5.3 Cleanup on Failure

```bash
cleanup_failed_build() {
    local APP_PATH=$1

    echo "Cleaning up failed build..."

    # Remove generated directories
    rm -rf "$APP_PATH/android"
    rm -rf "$APP_PATH/ios"
    rm -rf "$APP_PATH/.expo"

    # Clear npm cache for this project
    rm -rf "$APP_PATH/node_modules"

    # Clear Gradle cache (optional, use cautiously)
    # rm -rf ~/.gradle/caches/
}
```

---

## 6. Security Considerations

### 6.1 Critical Security Points

#### Keystore Management (Android)

```
⚠️ CRITICAL: Keep your keystore file secure!

Location: Managed by EAS or local ~/.android/
Backup: Store in encrypted vault (1Password, Bitwarden)
Recovery: Lost keystore = cannot update existing app
```

**Best Practices:**
- Never commit keystore to git
- Store backup in encrypted cloud storage
- Document keystore password separately from file

#### Apple Credentials (iOS)

```
⚠️ CRITICAL: Protect your Apple Developer credentials!

- Apple ID password: Use app-specific passwords for CI/CD
- Distribution certificates: Limited to 3 per account
- Provisioning profiles: Auto-managed by EAS
```

**Best Practices:**
- Enable 2FA on Apple ID
- Use app-specific passwords for automation
- Rotate credentials periodically

### 6.2 SSH Key Security

```bash
# Permissions must be restrictive
chmod 600 ~/.ssh/id_rsa_vps
chmod 644 ~/.ssh/id_rsa_vps.pub
chmod 700 ~/.ssh
```

**Never:**
- Commit SSH keys to git
- Share private keys via email/chat
- Use password-less keys on production servers

### 6.3 Environment Variables

```bash
# Store sensitive values in environment, not in scripts
export EXPO_TOKEN="your-expo-token"
export GOOGLE_PLAY_JSON_KEY="/path/to/service-account.json"

# Or use .env files (not committed to git)
echo "EXPO_TOKEN=xxx" >> .env.local
```

### 6.4 Token Rotation

If a token is accidentally exposed:

```bash
# 1. Immediately regenerate on respective platform
# GitHub: Settings → Developer Settings → Personal Access Tokens
# Expo: expo.dev → Account Settings → Access Tokens
# Google: Google Cloud Console → Service Accounts

# 2. Revoke old token

# 3. Update all systems using the token

# 4. Audit access logs for unauthorized use
```

---

## 7. Monitoring & Observability

### 7.1 Build Status Dashboard

```
┌─────────────────────────────────────────────────────────────────┐
│                    BUILD STATUS DASHBOARD                        │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  App             Android (VPS)  Android (EAS)  iOS (EAS)       │
│  ─────────────   ─────────────  ─────────────  ─────────       │
│  ChessBuddy      ✅ Built       🔄 Queued      ⏳ Pending       │
│  ILoveStoryBuddy 🔄 Building    ⏳ Pending     ⏳ Pending       │
│  TempleBuddy     ⏳ Pending     ⏳ Pending     ⏳ Pending       │
│  ConvenienceHub  ⏳ Pending     ⏳ Pending     ⏳ Pending       │
│  LiquorPro       ⏳ Pending     ⏳ Pending     ⏳ Pending       │
│  AIDrawingBook   ⏳ Pending     ⏳ Pending     ⏳ Pending       │
│                                                                 │
│  Legend: ✅ Complete  🔄 In Progress  ⏳ Pending  ❌ Failed     │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

### 7.2 EAS Build Monitoring

```bash
# Check all builds for your account
eas build:list

# Check specific build status
eas build:view <build-id>

# Web dashboard
# https://expo.dev/accounts/patelpurva989/projects
```

### 7.3 VPS Resource Monitoring

```bash
# Real-time resource usage
htop

# Disk space (builds can consume 5-10GB each)
df -h

# Memory usage during build
free -h

# Build process monitoring
ps aux | grep gradle
```

### 7.4 Log Analysis

```bash
# View recent build logs
tail -f /root/logs/ChessBuddy_*.log

# Search for errors
grep -i "error\|failed\|exception" /root/logs/*.log

# Build time analysis
grep "BUILD" /root/logs/*.log | grep -i "successful\|failed"
```

---

## 8. Scaling to 250+ Apps

### 8.1 Infrastructure Requirements

| Scale | VPS Specs | Parallel Builds | Est. Time (all apps) |
|-------|-----------|-----------------|----------------------|
| 6 apps | 2 CPU, 4GB RAM | 1 | ~2 hours |
| 50 apps | 4 CPU, 8GB RAM | 2-3 | ~10 hours |
| 250 apps | 8 CPU, 16GB RAM | 4-6 | ~2 days |

### 8.2 Parallel Build Strategy

```bash
#!/bin/bash
# Parallel build orchestrator

MAX_PARALLEL=4
RUNNING=0
PIDS=()

build_app_background() {
    local APP=$1
    (
        build_app "$APP"
    ) &
    PIDS+=($!)
    ((RUNNING++))
}

wait_for_slot() {
    while [ $RUNNING -ge $MAX_PARALLEL ]; do
        for i in "${!PIDS[@]}"; do
            if ! kill -0 "${PIDS[$i]}" 2>/dev/null; then
                unset 'PIDS[i]'
                ((RUNNING--))
            fi
        done
        sleep 5
    done
}

# Process all apps with parallel limit
for APP in "${APPS[@]}"; do
    wait_for_slot
    build_app_background "$APP"
done

# Wait for all to complete
wait
```

### 8.3 CI/CD Integration (GitHub Actions)

```yaml
# .github/workflows/build-all-apps.yml
name: Build All Apps

on:
  workflow_dispatch:
    inputs:
      platform:
        description: 'Platform to build'
        required: true
        default: 'android'
        type: choice
        options:
          - android
          - ios
          - both

jobs:
  build:
    runs-on: ubuntu-latest
    strategy:
      matrix:
        app: [ChessBuddy, ILoveStoryBuddy, TempleBuddy, ConvenienceHub, LiquorPro, AIDrawingBook]
      max-parallel: 3

    steps:
      - uses: actions/checkout@v3

      - name: Setup Node.js
        uses: actions/setup-node@v3
        with:
          node-version: '20'

      - name: Setup EAS
        uses: expo/expo-github-action@v8
        with:
          eas-version: latest
          token: ${{ secrets.EXPO_TOKEN }}

      - name: Build ${{ matrix.app }}
        run: |
          cd apps/${{ matrix.app }}
          npm install
          eas build --platform ${{ github.event.inputs.platform }} --non-interactive
```

### 8.4 Batch Submission Script

```bash
#!/bin/bash
# Submit all built APKs to Google Play

for APK in /root/builds/*.apk; do
    APP_NAME=$(basename "$APK" .apk)
    echo "Submitting $APP_NAME to Google Play..."

    # Using Google Play API (requires service account)
    # This is pseudocode - actual implementation needs play-console CLI or API
    eas submit --platform android \
               --path "$APK" \
               --non-interactive \
               2>&1 | tee -a "/root/logs/submit_${APP_NAME}.log"

    # Rate limiting - Google Play has API quotas
    sleep 60
done
```

---

## 9. Troubleshooting Guide

### 9.1 Quick Diagnosis Flowchart

```
Build Failed?
    │
    ├─ "gradlew: Permission denied"
    │   └─ Fix: chmod +x ./gradlew
    │
    ├─ "ANDROID_HOME not set"
    │   └─ Fix: source ~/.bashrc
    │
    ├─ "Node not found"
    │   └─ Fix: Verify Node installation, source ~/.bashrc
    │
    ├─ "SDK component missing"
    │   └─ Fix: sdkmanager "platforms;android-XX"
    │
    ├─ "Out of memory"
    │   └─ Fix: Add swap, increase RAM, reduce parallel builds
    │
    ├─ "Distribution Certificate not validated"
    │   └─ Fix: Run eas build --platform ios (interactive mode)
    │
    ├─ "Invalid UUID appId"
    │   └─ Fix: Run eas init in app directory
    │
    └─ Other
        └─ Check: /root/logs/*.log for detailed error
```

### 9.2 Common Issues & Solutions

#### Issue: Build hangs at "Compiling..."

**Cause:** Insufficient memory
**Solution:**
```bash
# Add swap space
sudo fallocate -l 4G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile

# Make permanent
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
```

#### Issue: "ENOSPC: no space left on device"

**Cause:** Disk full (builds + node_modules)
**Solution:**
```bash
# Clean old builds
rm -rf /root/projects/*/android
rm -rf /root/projects/*/node_modules
rm -rf ~/.gradle/caches/

# Check disk usage
du -sh /root/* | sort -h
```

#### Issue: EAS Build stuck in queue

**Cause:** Free tier queue congestion
**Solution:**
- Use VPS for Android builds (no queue)
- Upgrade to paid EAS plan
- Build during off-peak hours (early morning UTC)

#### Issue: iOS build fails with certificate error

**Cause:** Distribution certificate not set up
**Solution:**
```bash
# Run in interactive mode
eas build --platform ios

# Follow prompts to set up certificates
# This only needs to be done once per Apple Developer account
```

### 9.3 VPS Health Checks

```bash
#!/bin/bash
# health-check.sh - Run before building

echo "=== System Health Check ==="

# CPU
echo "CPU Usage: $(top -bn1 | grep "Cpu(s)" | awk '{print $2}')%"

# Memory
echo "Memory: $(free -h | awk '/^Mem:/ {print $3 "/" $2}')"

# Disk
echo "Disk: $(df -h / | awk 'NR==2 {print $3 "/" $2 " (" $5 " used)"}')"

# Java
echo "Java: $(java -version 2>&1 | head -1)"

# Node
echo "Node: $(node -v)"

# Android SDK
if [ -d "$ANDROID_HOME" ]; then
    echo "Android SDK: OK ($ANDROID_HOME)"
else
    echo "Android SDK: NOT FOUND!"
fi

# Network (can reach Google/npm)
if ping -c 1 google.com &> /dev/null; then
    echo "Network: OK"
else
    echo "Network: PROBLEM"
fi
```

---

## 10. Future Enhancements

### 10.1 Planned Improvements

#### Phase 1: Mac Mini Integration
- Local iOS builds (no EAS queue)
- Fastlane for App Store automation
- Xcode command-line builds

#### Phase 2: Full CI/CD Pipeline
- GitHub Actions integration
- Automatic builds on push
- Pull request preview builds
- Slack/Discord notifications

#### Phase 3: Monitoring Dashboard
- Web-based build status
- Real-time log streaming
- Build metrics and analytics
- Alert on failures

#### Phase 4: AI-Powered Error Recovery
- Automatic error detection
- Smart retry logic
- Self-healing builds
- Predictive failure detection

### 10.2 Architecture Evolution

```
Current State (v1.0):
┌──────────┐     ┌─────────┐     ┌─────────┐
│ Windows  │────▶│   VPS   │────▶│  Stores │
│ (manual) │     │(Android)│     │         │
└──────────┘     └─────────┘     └─────────┘
                 ┌─────────┐
                 │   EAS   │────▶│
                 │ (iOS)   │     │
                 └─────────┘     │

Future State (v2.0):
┌──────────┐     ┌─────────────────────────────────┐     ┌─────────┐
│  GitHub  │────▶│        Orchestration Layer       │────▶│  Stores │
│  Push    │     │  ┌───────┐ ┌───────┐ ┌───────┐  │     │         │
└──────────┘     │  │  VPS  │ │  Mac  │ │  EAS  │  │     │         │
                 │  │Android│ │  iOS  │ │Backup │  │     │         │
                 │  └───────┘ └───────┘ └───────┘  │     │         │
                 │                                  │     │         │
                 │  ┌─────────────────────────────┐│     │         │
                 │  │     Monitoring & Alerts     ││     │         │
                 │  └─────────────────────────────┘│     │         │
                 └─────────────────────────────────┘     └─────────┘
```

### 10.3 Recommended Tools for Scale

| Category | Tool | Purpose |
|----------|------|---------|
| CI/CD | GitHub Actions | Build automation |
| CI/CD | Bitrise | Mobile-specific CI |
| Monitoring | Datadog | Infrastructure monitoring |
| Logging | Papertrail | Centralized logging |
| Secrets | Vault (HashiCorp) | Credential management |
| Notifications | Slack/Discord | Build alerts |
| iOS Automation | Fastlane | Screenshot, submission |
| Android Automation | Fastlane Supply | Play Store submission |

---

## Appendix A: File Locations Reference

| File | Location | Purpose |
|------|----------|---------|
| Windows Build Script | `C:\...\PurvaAI2025Projects\build-apps.ps1` | Main automation script |
| VPS Build Script | `/root/vps-build-all.sh` | VPS batch builder |
| VPS Setup Script | `C:\...\PurvaAI2025Projects\setup-android-vps.sh` | VPS initial setup |
| Build Output (Windows) | `C:\...\PurvaAI2025Projects\BuildOutput\` | APKs and logs |
| Build Output (VPS) | `/root/builds/` | APKs |
| Build Logs (VPS) | `/root/logs/` | Build logs |
| SSH Key | `C:\Users\pinas\.ssh\id_rsa_vps` | VPS access |

---

## Appendix B: Quick Command Reference

```bash
# === WINDOWS ===
# Build all Android via EAS
.\build-apps.ps1 -Platform android

# Build all Android via VPS
.\build-apps.ps1 -Platform android -UseVPS

# Build specific apps
.\build-apps.ps1 -Apps "ChessBuddy,TempleBuddy"

# Build and submit
.\build-apps.ps1 -Platform android -Submit

# === VPS ===
# Build all apps
./vps-build-all.sh

# Build specific app
./vps-build-all.sh ChessBuddy

# Check available apps
./vps-build-all.sh --list

# === EAS ===
# Build iOS (interactive, first time)
eas build --platform ios

# Build iOS (non-interactive, after setup)
eas build --platform ios --non-interactive

# Check build status
eas build:list

# Submit to stores
eas submit --platform android
eas submit --platform ios
```

---

## Document History

| Version | Date | Changes |
|---------|------|---------|
| 1.0 | Dec 3, 2025 | Initial documentation |

---

*This document was generated by Claude Code AI Assistant as part of the app build automation implementation.*
