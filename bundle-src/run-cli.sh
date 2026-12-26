#!/usr/bin/env bash
# Interactive llama-cli on both Tesla T4 GPUs.
# Usage:
#   /opt/llama-t4/run-cli.sh
#   /opt/llama-t4/run-cli.sh /opt/llama-t4/models/model.gguf
set -euo pipefail

PREFIX="${LLAMA_T4_PREFIX:-/opt/llama-t4}"
# shellcheck disable=SC1091
source "$PREFIX/env.sh"

MODEL="${1:-${MODEL:-}}"
CTX="${CTX:-4096}"
NGL="${NGL:-999}"

if [[ -z "$MODEL" ]]; then
  shopt -s nullglob
  models=("$PREFIX/models/"*.gguf)
  shopt -u nullglob
  if [[ "${#models[@]}" -eq 1 ]]; then
    MODEL="${models[0]}"
  elif [[ "${#models[@]}" -eq 0 ]]; then
    echo "فایل GGUF پیدا نشد. مدل را در $PREFIX/models بگذارید یا مسیر را به اسکریپت بدهید." >&2
    exit 1
  else
    echo "چند فایل GGUF پیدا شد. مسیر مدل را مشخص کنید:" >&2
    printf '  %s\n' "${models[@]}" >&2
    exit 1
  fi
fi

if [[ ! -f "$MODEL" ]]; then
  echo "مدل پیدا نشد: $MODEL" >&2
  exit 1
fi

exec "$PREFIX/bin/llama-cli" \
  --model "$MODEL" \
  --n-gpu-layers "$NGL" \
  --split-mode layer \
  --tensor-split 1,1 \
  --ctx-size "$CTX"
