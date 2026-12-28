#!/usr/bin/env bash
# Confere a sintaxe de todos os scripts com os autoloads presentes
cd "$(dirname "$0")/.."; timeout 40 godot --headless --path . --import >/dev/null 2>&1; timeout 30 godot --headless --path . res://tools/chk.tscn 2>&1 | grep -E -A1 "Parse Error|Compile Error|FALHA|chk ok" | grep -v "^--"
