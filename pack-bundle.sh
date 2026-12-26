#!/usr/bin/env bash
# Assemble llama-t4-offline/ and write dist/llama-t4-offline-ubuntu24.04.tar
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK="$ROOT/work"
STAGE="$ROOT/dist/llama-t4-offline"
OUT="$ROOT/dist/llama-t4-offline-ubuntu24.04.tar"
BIN="$WORK/src/llama.cpp/build-cuda/bin"
CUDA="$WORK/cuda-prefix"

rm -rf "$STAGE"
mkdir -p "$STAGE/driver" "$STAGE/debs" "$STAGE/runtime/bin" "$STAGE/runtime/lib" "$STAGE/cuda" "$STAGE/src" "$STAGE/models" "$STAGE/licenses"

cp -a "$ROOT/bundle-src/." "$STAGE/"
cp -a "$WORK/downloads/NVIDIA-Linux-x86_64-580.167.08.run" "$STAGE/driver/"
cp -a "$WORK/debs/." "$STAGE/debs/"

# Prebuilt llama.cpp CUDA binaries and their shared libraries.
cp -a "$BIN/llama-server" "$BIN/llama-cli" "$BIN/llama-bench" "$STAGE/runtime/bin/"
cp -a "$BIN"/lib*.so* "$STAGE/runtime/lib/"

# CUDA runtime libraries required to load the CUDA backend.
# libcuda.so.1 is intentionally omitted: it comes from the NVIDIA driver.
cp -a "$CUDA"/lib/libcudart.so* "$STAGE/runtime/lib/"
cp -a "$CUDA"/lib/libcublas.so* "$STAGE/runtime/lib/"
cp -a "$CUDA"/lib/libcublasLt.so* "$STAGE/runtime/lib/"
cp -a "$CUDA"/lib/libnvJitLink.so* "$STAGE/runtime/lib/"

# Full extracted CUDA toolkit for an offline rebuild.
cp -a "$CUDA/." "$STAGE/cuda/"
rm -rf "$STAGE/cuda/lib/stubs"

# llama.cpp source, without the local build tree.
tar -C "$WORK/src" \
  --exclude='llama.cpp/.git' \
  --exclude='llama.cpp/build-cuda' \
  --exclude='llama.cpp/build' \
  --exclude='llama.cpp/models/*.gguf' \
  -cf - llama.cpp | tar -C "$STAGE/src" -xf -

chmod +x "$STAGE"/*.sh "$STAGE/runtime/bin/"*

# Record checksums of the payload, excluding the checksum file itself.
(
  cd "$STAGE"
  find . -type f ! -name SHA256SUMS -print0 | sort -z | xargs -0 sha256sum > SHA256SUMS
)

rm -f "$OUT"
tar -C "$ROOT/dist" -cf "$OUT" llama-t4-offline
sha256sum "$OUT" | tee "$ROOT/dist/llama-t4-offline-ubuntu24.04.tar.sha256"
ls -lh "$OUT"
echo "PACK_OK $OUT"
