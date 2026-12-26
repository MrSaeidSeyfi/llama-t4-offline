#!/usr/bin/env bash
# Source this file before running the bundled tools by hand:
#   source /opt/llama-t4/env.sh
PREFIX="${LLAMA_T4_PREFIX:-/opt/llama-t4}"
export LLAMA_T4_PREFIX="$PREFIX"
export PATH="$PREFIX/bin:$PREFIX/cuda/bin:$PATH"
export LD_LIBRARY_PATH="$PREFIX/lib:$PREFIX/cuda/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export CUDA_HOME="$PREFIX/cuda"
export CUDA_PATH="$PREFIX/cuda"
export CUDA_VISIBLE_DEVICES="${CUDA_VISIBLE_DEVICES:-0,1}"
