#!/usr/bin/env bash
# Offline installer for Ubuntu 24.04 x86_64 + 2x NVIDIA Tesla T4.
# Installs build tools, the NVIDIA driver, CUDA runtime libraries, and llama.cpp.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PREFIX="${LLAMA_T4_PREFIX:-/opt/llama-t4}"
DRIVER_RUN="$ROOT/driver/NVIDIA-Linux-x86_64-580.167.08.run"
EXPECTED_KERNEL="6.8.0-53-generic"
LOG="/var/log/llama-t4-install.log"

if [[ "${EUID}" -ne 0 ]]; then
  echo "این نصب باید با root اجرا شود: sudo ./install.sh" >&2
  exit 1
fi

mkdir -p "$(dirname "$LOG")"
exec > >(tee -a "$LOG") 2>&1

echo "=== llama-t4 offline install $(date -Is) ==="
echo "bundle: $ROOT"
echo "prefix: $PREFIX"

need_file() {
  if [[ ! -e "$1" ]]; then
    echo "فایل لازم داخل بسته نیست: $1" >&2
    exit 1
  fi
}

need_file "$DRIVER_RUN"
need_file "$ROOT/runtime/bin/llama-server"
need_file "$ROOT/runtime/lib/libggml-cuda.so"
need_file "$ROOT/runtime/lib/libcudart.so.12"
need_file "$ROOT/runtime/lib/libcublas.so.12"
need_file "$ROOT/runtime/lib/libcublasLt.so.12"
need_file "$ROOT/cuda/bin/nvcc"
need_file "$ROOT/debs"

arch="$(uname -m)"
if [[ "$arch" != "x86_64" ]]; then
  echo "این بسته فقط برای x86_64 ساخته شده است. معماری فعلی: $arch" >&2
  exit 1
fi

if [[ -r /etc/os-release ]]; then
  # shellcheck disable=SC1091
  . /etc/os-release
  echo "OS: ${PRETTY_NAME:-unknown}"
  if [[ "${ID:-}" != "ubuntu" || "${VERSION_ID:-}" != "24.04" ]]; then
    echo "هشدار: بسته برای Ubuntu 24.04 آماده شده است. سیستم فعلی ممکن است ناسازگار باشد."
  fi
else
  echo "هشدار: /etc/os-release پیدا نشد."
fi

kernel="$(uname -r)"
echo "kernel: $kernel"
if [[ "$kernel" != "$EXPECTED_KERNEL" ]]; then
  echo "کرنل این سرور $kernel است، ولی هدرهای داخل بسته برای $EXPECTED_KERNEL هستند." >&2
  echo "ماژول NVIDIA باید دقیقاً با کرنل در حال اجرا ساخته شود. کرنل را به $EXPECTED_KERNEL برگردانید یا هدر همان کرنل را جداگانه اضافه کنید." >&2
  exit 1
fi

if ! command -v lspci >/dev/null 2>&1; then
  echo "lspci هنوز نصب نیست؛ بعد از نصب بسته‌های آفلاین دوباره بررسی می‌شود."
fi

echo "--- نصب بسته‌های آفلاین لازم برای ساخت ماژول درایور ---"
shopt -s nullglob
deb_files=("$ROOT"/debs/*.deb)
shopt -u nullglob
if [[ "${#deb_files[@]}" -eq 0 ]]; then
  echo "هیچ فایل deb داخل بسته نیست." >&2
  exit 1
fi

missing=()
for deb in "${deb_files[@]}"; do
  pkg="$(dpkg-deb -f "$deb" Package)"
  status="$(dpkg-query -W -f='${db:Status-Abbrev}' "$pkg" 2>/dev/null || true)"
  if [[ "$status" != ii* ]]; then
    missing+=("$deb")
  fi
done

if [[ "${#missing[@]}" -eq 0 ]]; then
  echo "همه بسته‌های لازم از قبل نصب هستند."
else
  echo "تعداد بسته‌های نصب‌نشده: ${#missing[@]}"
  installed_ok=0
  for pass in 1 2 3 4 5 6 7 8; do
    echo "dpkg pass $pass"
    if dpkg -i "${missing[@]}"; then
      installed_ok=1
      break
    fi
    dpkg --configure -a || true
  done
  if [[ "$installed_ok" -ne 1 ]]; then
    echo "نصب بعضی بسته‌های آفلاین کامل نشد. خروجی dpkg را در $LOG ببینید." >&2
    exit 1
  fi
fi

if [[ ! -d "/lib/modules/${kernel}/build" ]]; then
  echo "مسیر ساخت کرنل پیدا نشد: /lib/modules/${kernel}/build" >&2
  echo "بسته linux-headers-${kernel} باید نصب شده باشد." >&2
  exit 1
fi

if ! command -v gcc >/dev/null 2>&1 || ! command -v make >/dev/null 2>&1; then
  echo "gcc یا make بعد از نصب بسته‌ها در دسترس نیست." >&2
  exit 1
fi

echo "--- کارت‌های NVIDIA روی PCI ---"
if command -v lspci >/dev/null 2>&1; then
  lspci -nnk | grep -A4 -i nvidia || echo "هیچ دستگاه NVIDIA روی PCI دیده نشد."
else
  echo "lspci در دسترس نیست."
fi

echo "--- غیرفعال کردن nouveau ---"
install -d /etc/modprobe.d
cat > /etc/modprobe.d/blacklist-nouveau.conf << 'EOF'
blacklist nouveau
options nouveau modeset=0
EOF
if command -v update-initramfs >/dev/null 2>&1; then
  update-initramfs -u
fi

if command -v mokutil >/dev/null 2>&1; then
  sb_state="$(mokutil --sb-state 2>/dev/null || true)"
  echo "Secure Boot: ${sb_state:-unknown}"
  if echo "$sb_state" | grep -qi 'enabled'; then
    echo "Secure Boot روشن است. ماژول درایور این نصب‌کننده امضای Ubuntu ندارد و ممکن است بارگذاری نشود."
    echo "Secure Boot را در firmware/VMware خاموش کنید یا کلید ماژول را enroll کنید."
  fi
fi

driver_ready=0
if command -v nvidia-smi >/dev/null 2>&1 && nvidia-smi >/dev/null 2>&1; then
  echo "درایور NVIDIA از قبل فعال است."
  nvidia-smi -L || true
  driver_ready=1
else
  echo "--- نصب درایور NVIDIA 580.167.08 ---"
  if lsmod | grep -q '^nouveau'; then
    echo "nouveau هنوز بارگذاری است. نصب‌کننده تلاش می‌کند آن را غیرفعال کند؛ بعد از نصب reboot لازم است."
  fi
  sh "$DRIVER_RUN" \
    --silent \
    --dkms \
    --no-questions \
    --ui=none \
    --no-opengl-files \
    --kernel-module-type=proprietary \
    --install-libglvnd
  if command -v nvidia-smi >/dev/null 2>&1 && nvidia-smi >/dev/null 2>&1; then
    driver_ready=1
  fi
fi

echo "--- نصب runtime در $PREFIX ---"
install -d "$PREFIX/bin" "$PREFIX/lib" "$PREFIX/cuda" "$PREFIX/models" "$PREFIX/licenses"
cp -a "$ROOT/runtime/bin/." "$PREFIX/bin/"
cp -a "$ROOT/runtime/lib/." "$PREFIX/lib/"
cp -a "$ROOT/cuda/." "$PREFIX/cuda/"
cp -a "$ROOT/licenses/." "$PREFIX/licenses/"
if [[ -d "$ROOT/src" ]]; then
  rm -rf "$PREFIX/src"
  cp -a "$ROOT/src" "$PREFIX/src"
fi
install -m 0755 "$ROOT/env.sh" "$PREFIX/env.sh"
install -m 0755 "$ROOT/verify.sh" "$PREFIX/verify.sh"
install -m 0755 "$ROOT/run-server.sh" "$PREFIX/run-server.sh"
install -m 0755 "$ROOT/run-cli.sh" "$PREFIX/run-cli.sh"
install -m 0755 "$ROOT/rebuild.sh" "$PREFIX/rebuild.sh"
install -m 0644 "$ROOT/README.md" "$PREFIX/README.md"
install -m 0644 "$ROOT/VERSION" "$PREFIX/VERSION"

# Keep bundled CUDA runtime visible to the installed binaries.
cat > /etc/ld.so.conf.d/llama-t4.conf << EOF
$PREFIX/lib
$PREFIX/cuda/lib
EOF
ldconfig

ln -sfn "$PREFIX/bin/llama-server" /usr/local/bin/llama-server
ln -sfn "$PREFIX/bin/llama-cli" /usr/local/bin/llama-cli
ln -sfn "$PREFIX/bin/llama-bench" /usr/local/bin/llama-bench
ln -sfn "$PREFIX/cuda/bin/nvcc" /usr/local/bin/nvcc
ln -sfn "$PREFIX/verify.sh" /usr/local/bin/llama-t4-verify
ln -sfn "$PREFIX/run-server.sh" /usr/local/bin/llama-t4-server

# Do not overwrite a model the operator already placed in the prefix.
if [[ -d "$ROOT/models" ]]; then
  shopt -s nullglob
  for item in "$ROOT/models/"*; do
    base="$(basename "$item")"
    if [[ ! -e "$PREFIX/models/$base" ]]; then
      cp -a "$item" "$PREFIX/models/"
    fi
  done
  shopt -u nullglob
fi

echo
echo "=== نصب فایل‌ها تمام شد ==="
echo "لاگ: $LOG"
echo "مدل GGUF را در $PREFIX/models قرار دهید."

if [[ "$driver_ready" -eq 1 ]]; then
  echo "درایور فعال است. برای بررسی اجرا کنید: sudo $PREFIX/verify.sh"
  "$PREFIX/verify.sh" || true
else
  echo "درایور نصب شد، ولی nvidia-smi هنوز GPU را نشان نمی‌دهد."
  echo "سرور را reboot کنید، بعد اجرا کنید: sudo $PREFIX/verify.sh"
  echo "اگر بعد از reboot هم GPU دیده نشد، PCI passthrough کارت‌های T4 در VMware را بررسی کنید."
fi
