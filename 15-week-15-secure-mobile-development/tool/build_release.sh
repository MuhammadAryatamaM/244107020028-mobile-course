#!/usr/bin/env bash
set -euo pipefail

# Builds obfuscated release artifacts and keeps the symbol files needed for
# Crashlytics stack-trace symbolication.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

SYMBOLS_DIR="build/symbols"
mkdir -p "$SYMBOLS_DIR"

flutter build appbundle --release \
  --obfuscate \
  --split-debug-info="$SYMBOLS_DIR"

flutter build apk --release \
  --obfuscate \
  --split-debug-info="$SYMBOLS_DIR"

AAB="build/app/outputs/bundle/release/app-release.aab"
APK="build/app/outputs/flutter-apk/app-release.apk"

echo
echo "Artifacts"
ls -lh "$AAB" "$APK"
echo
echo "SHA-256"
sha256sum "$AAB" "$APK"
echo
echo "Symbol files"
find "$SYMBOLS_DIR" -maxdepth 1 -type f | sort
