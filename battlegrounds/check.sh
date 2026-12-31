#!/usr/bin/env bash
# Verificação completa: tipos, lint, testes e geração do lugar.
# LUAU_LSP_TYPES aponta para o globalTypes.d.luau do luau-lsp (opcional).
set -euo pipefail
cd "$(dirname "$0")"

rojo sourcemap default.project.json --output sourcemap.json
if command -v luau-lsp >/dev/null && [ -n "${LUAU_LSP_TYPES:-}" ]; then
	luau-lsp analyze --sourcemap=sourcemap.json --definitions=@roblox="$LUAU_LSP_TYPES" src
fi
selene src
lune run tests/run
rojo build default.project.json --output Battlegrounds.rbxlx
