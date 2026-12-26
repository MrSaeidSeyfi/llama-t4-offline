#!/usr/bin/env bash
# Check driver, both Tesla T4 GPUs, CUDA libraries, and the llama.cpp CUDA backend.
set -euo pipefail

PREFIX="${LLAMA_T4_PREFIX:-/opt/llama-t4}"
if [[ ! -f "$PREFIX/env.sh" ]]; then
  echo "ابتدا sudo ./install.sh را اجرا کنید تا فایل‌ها در $PREFIX نصب شوند." >&2
  exit 1
fi
# shellcheck disable=SC1091
source "$PREFIX/env.sh"

fail=0
ok() { echo "OK   $*"; }
bad() { echo "FAIL $*"; fail=1; }
warn() { echo "WARN $*"; }

echo "=== llama-t4 verify $(date -Is) ==="
echo "kernel: $(uname -r)"
echo "arch:   $(uname -m)"

if command -v lspci >/dev/null 2>&1; then
  echo "--- PCI ---"
  lspci -nnk | grep -A4 -i nvidia || bad "دستگاه NVIDIA روی PCI دیده نشد"
else
  warn "lspci نصب نیست"
fi

if command -v nvidia-smi >/dev/null 2>&1 && nvidia-smi >/dev/null 2>&1; then
  ok "nvidia-smi اجرا شد"
  nvidia-smi -L || true
  gpu_count="$(nvidia-smi -L | grep -c '^GPU ' || true)"
  if [[ "$gpu_count" -ge 2 ]]; then
    ok "دو GPU یا بیشتر دیده شد ($gpu_count)"
  elif [[ "$gpu_count" -eq 1 ]]; then
    warn "فقط یک GPU دیده شد؛ انتظار دو Tesla T4 است"
  else
    bad "nvidia-smi هیچ GPU برنگرداند"
  fi
  nvidia-smi --query-gpu=name,memory.total,driver_version,pci.bus_id --format=csv || true
else
  bad "nvidia-smi کار نمی‌کند. اگر نصب تازه است reboot کنید."
fi

if [[ -r /proc/driver/nvidia/version ]]; then
  ok "ماژول کرنل NVIDIA بارگذاری شده"
  cat /proc/driver/nvidia/version
else
  bad "/proc/driver/nvidia/version موجود نیست"
fi

if ldconfig -p | grep -q 'libcuda\.so\.1'; then
  ok "libcuda.so.1 در سیستم هست"
else
  bad "libcuda.so.1 پیدا نشد"
fi

server="$PREFIX/bin/llama-server"
if [[ ! -x "$server" ]]; then
  bad "llama-server نصب نشده: $server"
else
  ok "llama-server موجود است"
  echo "--- وابستگی کتابخانه‌ها ---"
  if ldd "$server" | grep -q 'not found'; then
    bad "بعضی کتابخانه‌های llama-server پیدا نشدند"
    ldd "$server" | grep 'not found' || true
  else
    ok "همه کتابخانه‌های llama-server پیدا شدند"
  fi
  if ldd "$PREFIX/lib/libggml-cuda.so" | grep -q 'not found'; then
    bad "کتابخانه CUDA مربوط به llama.cpp ناقص است"
    ldd "$PREFIX/lib/libggml-cuda.so" | grep 'not found' || true
  else
    ok "libggml-cuda.so به کتابخانه‌های CUDA وصل است"
  fi

  echo "--- دستگاه‌های llama.cpp ---"
  if "$server" --list-devices; then
    ok "llama-server فهرست دستگاه را چاپ کرد"
  else
    bad "llama-server --list-devices شکست خورد"
  fi
fi

if [[ -x "$PREFIX/cuda/bin/nvcc" ]]; then
  "$PREFIX/cuda/bin/nvcc" --version | sed -n '1,4p'
  ok "nvcc داخل بسته اجرا شد"
else
  bad "nvcc در $PREFIX/cuda/bin/nvcc نیست"
fi

model_count="$(find "$PREFIX/models" -maxdepth 1 -type f -name '*.gguf' 2>/dev/null | wc -l | tr -d ' ')"
if [[ "$model_count" -eq 0 ]]; then
  warn "هنوز فایل GGUF در $PREFIX/models نیست. مدل را بعداً اضافه کنید."
else
  ok "$model_count فایل GGUF پیدا شد"
fi

echo
if [[ "$fail" -eq 0 ]]; then
  echo "بررسی سخت‌افزار و runtime موفق بود."
  exit 0
fi
echo "بررسی ناموفق بود. جزئیات بالا را ببینید."
exit 1
