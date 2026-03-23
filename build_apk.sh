#!/usr/bin/env bash
# build_apk.sh — Full local release APK build script
# Run from the JOBHUNTINGAPP root folder:  ./build_apk.sh

set -e

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FLUTTER_DIR="$ROOT_DIR/flutter_app"
APK_OUT="$FLUTTER_DIR/build/app/outputs/flutter-apk/app-release.apk"
FINAL_APK="$ROOT_DIR/JobHunter-release.apk"

echo ""
echo "╔══════════════════════════════════════════╗"
echo "║   JobHunter — Release APK Builder        ║"
echo "╚══════════════════════════════════════════╝"
echo ""

# ── Step 1: Check Flutter ─────────────────────────────────────────────────────
echo "▶ Step 1/5 — Checking Flutter installation..."
if ! command -v flutter &>/dev/null; then
    echo ""
    echo "❌ Flutter not found in PATH."
    echo ""
    echo "Install Flutter:"
    echo "  1. Download: https://docs.flutter.dev/get-started/install/linux"
    echo "  2. Extract to ~/flutter"
    echo "  3. Add to PATH: export PATH=\"\$PATH:\$HOME/flutter/bin\""
    echo "  4. Run: flutter doctor"
    echo ""
    exit 1
fi

FLUTTER_VERSION=$(flutter --version 2>/dev/null | head -1)
echo "   ✅ $FLUTTER_VERSION"

# ── Step 2: Check Android SDK ─────────────────────────────────────────────────
echo ""
echo "▶ Step 2/5 — Checking Android SDK..."
if [ -z "$ANDROID_HOME" ] && [ -z "$ANDROID_SDK_ROOT" ]; then
    echo "   ⚠️  ANDROID_HOME not set. Flutter may still find it automatically."
    echo "   If build fails, set: export ANDROID_HOME=\$HOME/Android/Sdk"
else
    echo "   ✅ Android SDK: ${ANDROID_HOME:-$ANDROID_SDK_ROOT}"
fi

# ── Step 3: Verify signing config ────────────────────────────────────────────
echo ""
echo "▶ Step 3/5 — Checking signing configuration..."

JKS_FILE="$FLUTTER_DIR/android/app/jobhunter-release.jks"
KEY_PROPS="$FLUTTER_DIR/android/key.properties"

if [ ! -f "$JKS_FILE" ]; then
    echo "   ⚠️  Keystore not found. Generating new keystore..."
    keytool -genkey -v \
        -keystore "$JKS_FILE" \
        -keyalg RSA -keysize 2048 -validity 10000 \
        -alias jobhunter \
        -dname "CN=JobHunter App, OU=Mobile, O=JOBHUNTINGAPP, L=India, S=Kerala, C=IN" \
        -storepass jobhunter2024 \
        -keypass jobhunter2024
    echo "   ✅ Keystore generated: $JKS_FILE"
fi

if [ ! -f "$KEY_PROPS" ]; then
    echo "   Creating key.properties..."
    cat > "$KEY_PROPS" << EOF
storePassword=jobhunter2024
keyPassword=jobhunter2024
keyAlias=jobhunter
storeFile=jobhunter-release.jks
EOF
    echo "   ✅ key.properties created"
fi

echo "   ✅ Signing config ready"

# ── Step 4: Get dependencies & build ─────────────────────────────────────────
echo ""
echo "▶ Step 4/5 — Installing Flutter dependencies..."
cd "$FLUTTER_DIR"
flutter pub get
echo "   ✅ Dependencies installed"

echo ""
echo "▶ Step 5/5 — Building release APK..."
echo "   (This may take 2-5 minutes on first build)"
echo ""

flutter build apk --release

# ── Done ──────────────────────────────────────────────────────────────────────
if [ -f "$APK_OUT" ]; then
    cp "$APK_OUT" "$FINAL_APK"
    APK_SIZE=$(du -sh "$FINAL_APK" | cut -f1)
    echo ""
    echo "╔══════════════════════════════════════════════════════════╗"
    echo "║   ✅ BUILD SUCCESSFUL                                    ║"
    echo "╠══════════════════════════════════════════════════════════╣"
    printf "║   APK:  %-49s ║\n" "JobHunter-release.apk ($APK_SIZE)"
    echo "╚══════════════════════════════════════════════════════════╝"
    echo ""
    echo "Next steps:"
    echo "  Install on device:  adb install $FINAL_APK"
    echo "  Or:                 flutter install"
    echo "  Push to GitHub:     ./push_and_release.sh release"
    echo ""
else
    echo ""
    echo "❌ Build failed. APK not found at expected path."
    echo "   Run 'flutter doctor' and fix any issues, then try again."
    exit 1
fi
