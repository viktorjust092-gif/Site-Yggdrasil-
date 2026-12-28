#!/usr/bin/env bash
# Gera build/CinzasDeYggdrasil.apk. Requer: godot 4.5.1 + export templates, Java, apksigner.
# A chave fica em ~/.cinzas (fora do repositorio). GUARDE-A: atualizacoes precisam da mesma chave.
set -euo pipefail
cd "$(dirname "$0")/.."
K=${CINZAS_KEYSTORE:-$HOME/.cinzas/cinzas.keystore}; PW=${CINZAS_KEYPASS:-cinzas}
mkdir -p "$(dirname "$K")" build
[ -f "$K" ] || keytool -genkeypair -keystore "$K" -storepass "$PW" -keypass "$PW" -alias cinzas -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=CinzasDeYggdrasil" >/dev/null 2>&1
# sem Android SDK: o export sem gradle so usa o apksigner, entao basta montar a pasta com o do sistema
SDK=${ANDROID_HOME:-$HOME/Android/Sdk}
if [ ! -d "$SDK/build-tools" ]; then
  mkdir -p "$SDK/build-tools/35.0.0" "$SDK/platform-tools"; ln -sf "$(command -v apksigner)" "$SDK/build-tools/35.0.0/apksigner"
  [ -e "$SDK/platform-tools/adb" ] || { printf '#!/bin/sh\nexit 0\n' > "$SDK/platform-tools/adb"; chmod +x "$SDK/platform-tools/adb"; }
fi
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$K" GODOT_ANDROID_KEYSTORE_RELEASE_USER=cinzas GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$PW"
godot --headless --path . --import >/dev/null 2>&1 || true
godot --headless --path . --export-release Android build/CinzasDeYggdrasil.apk
