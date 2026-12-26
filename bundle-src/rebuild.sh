#!/usr/bin/env bash
# Rebuild the bundled llama.cpp against the bundled CUDA toolkit.
# The installed driver must already work. No network is used.
set -euo pipefail

PREFIX="${LLAMA_T4_PREFIX:-/opt/llama-t4}"
# shellcheck disable=SC1091
source "$PREFIX/env.sh"

if [[ ! -d "$PREFIX/src/llama.cpp" ]]; then
  echo "سورس llama.cpp در $PREFIX/src/llama.cpp نیست." >&2
  exit 1
fi
if ! command -v cmake >/dev/null 2>&1 || ! command -v g++ >/dev/null 2>&1; then
  echo "برای rebuild باید cmake و g++ نصب باشند. install.sh بسته‌های آفلاین را نصب می‌کند." >&2
  exit 1
fi

BUILD="$PREFIX/src/llama.cpp/build-cuda"
cmake -S "$PREFIX/src/llama.cpp" -B "$BUILD" \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_C_COMPILER=/usr/bin/gcc \
  -DCMAKE_CXX_COMPILER=/usr/bin/g++ \
  -DGGML_CUDA=ON \
  -DCMAKE_CUDA_ARCHITECTURES=75 \
  -DGGML_NATIVE=OFF \
  -DGGML_CUDA_NCCL=OFF \
  -DLLAMA_CURL=OFF \
  -DBUILD_SHARED_LIBS=ON \
  -DCMAKE_CUDA_COMPILER="$PREFIX/cuda/bin/nvcc" \
  -DCUDAToolkit_ROOT="$PREFIX/cuda" \
  -DCMAKE_PREFIX_PATH="$PREFIX/cuda"

cmake --build "$BUILD" --config Release -j"$(nproc)" --target llama-server llama-cli llama-bench

install -d "$PREFIX/bin" "$PREFIX/lib"
cp -a "$BUILD/bin/llama-server" "$BUILD/bin/llama-cli" "$BUILD/bin/llama-bench" "$PREFIX/bin/"
find "$BUILD" -name 'libggml*.so*' -o -name 'libllama*.so*' -o -name 'libmtmd*.so*' | while read -r lib; do
  cp -a "$lib" "$PREFIX/lib/"
done

echo "rebuild تمام شد. بررسی: $PREFIX/verify.sh"
