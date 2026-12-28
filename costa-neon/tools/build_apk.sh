#!/usr/bin/env bash
# Gera build/GangsterCity.apk. Requer: Godot 4.5.1 + export templates, Java e apksigner (Android SDK build-tools).
# A chave fica em ~/.gangstercity, fora do repositório. GUARDE-A: atualizações do app precisam da mesma chave.
set -euo pipefail
cd "$(dirname "$0")/.."
K=${GC_KEYSTORE:-$HOME/.gangstercity/release.keystore}
D=$(dirname "$K")
mkdir -p "$D" build; chmod 700 "$D"
[ -f "$D/senha" ] || { head -c 18 /dev/urandom | base64 | tr -d '/+=' > "$D/senha"; chmod 600 "$D/senha"; }
PW=${GC_KEYPASS:-$(cat "$D/senha")}
[ -f "$K" ] || keytool -genkeypair -keystore "$K" -storepass "$PW" -keypass "$PW" -alias gangster -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Gangster City" >/dev/null 2>&1
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$K" GODOT_ANDROID_KEYSTORE_RELEASE_USER=gangster GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$PW"
touch build/.gdignore
godot --headless --path . --import >/dev/null 2>&1 || true
godot --headless --path . --export-release Android build/GangsterCity.apk
