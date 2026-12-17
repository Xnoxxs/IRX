#!/usr/bin/env bash
# Reproducible Flutter Web build for Vercel (Vercel images do not ship Flutter).
# The SDK version is pinned in .flutter-version.
set -euo pipefail
cd "$(dirname "$0")/.."

FLUTTER_VERSION="$(tr -d '[:space:]' < .flutter-version)"
SDK_DIR=".flutter-sdk"

if [ ! -x "$SDK_DIR/bin/flutter" ]; then
  git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$SDK_DIR"
fi
export PATH="$PWD/$SDK_DIR/bin:$PATH"

flutter config --no-analytics >/dev/null
flutter --version
flutter pub get

# Optional overrides from Vercel environment variables (public values only).
DEFINES=()
[ -n "${SUPABASE_URL:-}" ] && DEFINES+=("--dart-define=SUPABASE_URL=$SUPABASE_URL")
[ -n "${SUPABASE_PUBLISHABLE_KEY:-}" ] && DEFINES+=("--dart-define=SUPABASE_PUBLISHABLE_KEY=$SUPABASE_PUBLISHABLE_KEY")

flutter build web --release ${DEFINES[@]+"${DEFINES[@]}"}
