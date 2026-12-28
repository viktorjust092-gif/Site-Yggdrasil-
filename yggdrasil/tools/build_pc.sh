#!/usr/bin/env bash
# Gera build/CinzasDeYggdrasil-Windows.zip e -Linux.zip. Requer: godot 4.5.2 + export templates, zip.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
godot --headless --path . --import >/dev/null 2>&1 || true
leia() { printf 'CINZAS DE YGGDRASIL 1.2.0\r\n\r\n%s\r\n\r\nTeclado e mouse: WASD move, mouse mira, clique esquerdo ataca, clique direito e 1 a 5 usam habilidades,\r\nespaco esquiva, Q pocao, R fusao, F interage, Esc opcoes, F11 tela cheia.\r\nControle: analogicos movem e miram, RT ataca, LT LB RB X Y B habilidades, A esquiva, Start menus.\r\n' "$1"; }
faz() { # nome-do-preset arquivo sufixo texto
  local d="build/$3/Cinzas de Yggdrasil"; mkdir -p "$d"
  godot --headless --path . --export-release "$1" "$d/$2"
  leia "$4" > "$d/LEIA-ME.txt"
  (cd "build/$3"; zip -q -r -FS "../CinzasDeYggdrasil-$3.zip" "Cinzas de Yggdrasil")
}
faz Windows CinzasDeYggdrasil.exe Windows 'Extraia a pasta e abra CinzasDeYggdrasil.exe. Se o Windows avisar que o editor e desconhecido, escolha Mais informacoes e Executar assim mesmo.'
faz Linux CinzasDeYggdrasil.x86_64 Linux 'Extraia a pasta e execute ./CinzasDeYggdrasil.x86_64'
