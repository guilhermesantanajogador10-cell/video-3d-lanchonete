#!/bin/bash
# Inicia ou retoma a gravação de todas as aulas e o publicador. Pode ser chamado de novo a qualquer hora.
# Uso: bash ferramentas/vozes/inicia.sh PASTA_DE_TRABALHO VENV/bin/python RAMO [ARQUIVO_DE_RODAPE]
set -eu
T=$(realpath -m "$1"); PY=$2; RAMO=$3; ROD=${4:+--rodape $(realpath "$4")}
A=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$T"
export HF_HUB_OFFLINE="${HF_HUB_OFFLINE:-1}"
nohup setsid python3 "$A/fila.py" --trab "$T" --python "$PY" >> "$T/fila.log" 2>&1 < /dev/null &
sleep 4
# shellcheck disable=SC2086
nohup setsid python3 "$A/publica.py" --trab "$T" --ramo "$RAMO" $ROD >> "$T/publica.log" 2>&1 < /dev/null &
sleep 2
tail -n 2 "$T/fila.log" "$T/publica.log"
pgrep -af "vozes/(fila|publica)\.py|narrar_chat\.py" | cut -c1-150
