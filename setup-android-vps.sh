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
