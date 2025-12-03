# App Build & Submit Automation Guide

## Quick Reference

### Current Status (as of setup)
| Platform | Automation Level | Requirements |
|----------|-----------------|--------------|
| Android (VPS) | Fully Automated | VPS setup complete |
| Android (EAS) | Fully Automated | One-time credential setup |
| iOS (EAS) | Semi-Automated | First run needs Apple credentials |
| iOS (Local) | Fully Automated | Requires Mac Mini |

---

## Android Builds

### Option 1: VPS Build (Recommended - No Queue Wait)

**On Windows (create ZIPs):**
```powershell
.\build-apps.ps1 -Platform android -UseVPS
```

**On VPS (via SSH or browser console):**
```bash
# Build all apps
./vps-build-all.sh

# Build specific app
./vps-build-all.sh ChessBuddy

# Check what's available
./vps-build-all.sh --list
```

**APKs saved to:** `/root/builds/`

### Option 2: EAS Cloud Build

```powershell
# Build all Android apps via EAS
.\build-apps.ps1 -Platform android

# Build specific apps
.\build-apps.ps1 -Platform android -Apps "ChessBuddy,TempleBuddy"

# Build and submit to Google Play
.\build-apps.ps1 -Platform android -Submit
```

---

## iOS Builds

### First Time Setup (Interactive - Required Once)

Run this in your terminal for EACH app:
```powershell
cd "C:\Users\pinas\...\ChessBuddy\app"
eas build --platform ios
```

You'll be prompted for:
1. Apple ID password
2. App-specific password (generate at appleid.apple.com)
3. Distribution certificate selection

### After Credentials Are Set Up

```powershell
# Build all iOS apps
.\build-apps.ps1 -Platform ios

# Build with non-interactive (after credentials set)
.\build-apps.ps1 -Platform ios -NonInteractive
```

### With Mac Mini (Future)

Once you have the Mac Mini:
- Can build locally without EAS queue
- Full automation possible
- Store credentials in Keychain

---

## Both Platforms

```powershell
# Build for both Android and iOS
.\build-apps.ps1 -Platform both

# Build and submit everything
.\build-apps.ps1 -Platform both -Submit
```

---

## VPS Connection Details

- **Host:** 72.61.11.62
- **User:** root
- **SSH Key:** `C:\Users\pinas\.ssh\id_rsa_vps`

### Connect via SSH:
```powershell
ssh -i ~/.ssh/id_rsa_vps root@72.61.11.62
```

### Upload files via WinSCP:
1. Host: 72.61.11.62
2. User: root
3. Use SSH key or password

---

## App Inventory

| App | Android Package | iOS Bundle |
|-----|----------------|------------|
| ChessBuddy | com.ilovechessbuddy.app | com.ilovechessbuddy.app |
| ILoveStoryBuddy | com.maharishiomsystems.ilovestorybuddy | com.maharishiomsystems.ilovestorybuddy |
| TempleBuddy | com.maharishiomsystems.templebuddy | com.maharishiomsystems.templebuddy |
| ConvenienceHub | com.maharishiomsystems.conveniencehub | com.maharishiomsystems.conveniencehub |
| LiquorPro | com.maharishiomsystems.liquorpro | com.maharishiomsystems.liquorpro |
| AIDrawingBook | com.maharishiomsystems.aidrawingbook | com.maharishiomsystems.aidrawingbook |

---

## Output Locations

- **Windows APKs:** `C:\Users\pinas\...\BuildOutput\android\`
- **Windows Logs:** `C:\Users\pinas\...\BuildOutput\logs\`
- **VPS APKs:** `/root/builds/`
- **VPS Logs:** `/root/logs/`

---

## Troubleshooting

### "Distribution Certificate not validated"
- Run `eas build --platform ios` (without --non-interactive)
- Enter Apple credentials when prompted

### "EAS project not configured"
- Run `eas init` in the app directory

### "Invalid UUID appId"
- Check app.json has correct `extra.eas.projectId`
- Run `eas init` to reconfigure

### VPS build fails with "gradlew permission denied"
```bash
chmod +x ./gradlew
```

### VPS build fails with "Node not found"
```bash
source ~/.bashrc
```

---

## Scaling to 250+ Apps

For your larger app portfolio:

1. **Batch Processing:** Add apps to the `$AllApps` array in `build-apps.ps1`
2. **Parallel Builds:** VPS can run multiple builds, EAS has queue limits
3. **CI/CD Pipeline:** Consider GitHub Actions or similar
4. **Monitoring:** Track builds via EAS dashboard or custom logging

---

## Links

- [EAS Build Dashboard](https://expo.dev/accounts/patelpurva989/projects)
- [Google Play Console](https://play.google.com/console)
- [App Store Connect](https://appstoreconnect.apple.com)
- [Create App-Specific Password](https://appleid.apple.com/account/manage)
