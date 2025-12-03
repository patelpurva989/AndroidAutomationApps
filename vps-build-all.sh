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
