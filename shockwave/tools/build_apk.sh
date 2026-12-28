#!/usr/bin/env bash
# Gera build/Shockwave.apk. Requer: godot 4.5.1 + export templates, Java, apksigner.
# A chave fica em ~/.shockwave (fora do repositorio). GUARDE-A: atualizacoes precisam da mesma chave.
set -euo pipefail
cd "$(dirname "$0")/.."
K=${SHOCKWAVE_KEYSTORE:-$HOME/.shockwave/shockwave.keystore}; PW=${SHOCKWAVE_KEYPASS:-shockwave}
mkdir -p "$(dirname "$K")" build
[ -f "$K" ] || keytool -genkeypair -keystore "$K" -storepass "$PW" -keypass "$PW" -alias shockwave -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Shockwave" >/dev/null 2>&1
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$K" GODOT_ANDROID_KEYSTORE_RELEASE_USER=shockwave GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$PW"
godot --headless --path . --import >/dev/null 2>&1 || true
godot --headless --path . --export-release Android build/Shockwave.apk
