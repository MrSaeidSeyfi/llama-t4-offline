# بسته آفلاین llama.cpp برای دو کارت Tesla T4

این بسته زیرساخت اجرای llama.cpp با GPU را روی سرور آفلاین آماده می‌کند. هیچ مدل GGUF داخل بسته نیست و باید جداگانه اضافه شود.

هدف سخت‌افزار:

- Ubuntu 24.04 x86_64
- کرنل `6.8.0-53-generic`
- دو عدد NVIDIA Tesla T4، هر کدام ۱۶ گیگابایت
- معماری CUDA: `sm_75`

محتوا:

- درایور NVIDIA 580.167.08
- بسته‌های آفلاین Ubuntu برای ساخت ماژول کرنل: هدر کرنل، gcc، make، dkms
- CUDA Toolkit 12.9 شامل `nvcc` و کتابخانه‌های runtime مثل `libcudart` و `libcublas`
- llama.cpp نسخه v1.2.0 که برای CUDA و `sm_75` ساخته شده است
- اسکریپت نصب، بررسی، و اجرا روی هر دو GPU

کتابخانه‌های CUDA جای درایور NVIDIA را نمی‌گیرند. اول درایور باید هر دو کارت را ببیند.

## نصب روی سرور بدون اینترنت

فایل tar را روی سرور باز کنید:

```bash
tar -xf llama-t4-offline-ubuntu24.04.tar
cd llama-t4-offline
sudo ./install.sh
```

اگر نصب‌کننده گفت reboot لازم است:

```bash
sudo reboot
```

بعد از بالا آمدن سرور:

```bash
sudo /opt/llama-t4/verify.sh
```

خروجی درست باید هر دو Tesla T4 را در `nvidia-smi` نشان دهد و `llama-server --list-devices` باید دستگاه CUDA را فهرست کند.

## اضافه کردن مدل و اجرا

فایل `.gguf` را در این مسیر بگذارید:

```bash
sudo cp /path/to/model.gguf /opt/llama-t4/models/
```

سرور HTTP:

```bash
/opt/llama-t4/run-server.sh
```

سرویس روی `http://0.0.0.0:8080` گوش می‌دهد. هر دو GPU با تقسیم لایه‌ای استفاده می‌شوند:

- `--n-gpu-layers 999`
- `--split-mode layer`
- `--tensor-split 1,1`
- `CUDA_VISIBLE_DEVICES=0,1`

گفتگوی متنی:

```bash
/opt/llama-t4/run-cli.sh
```

اگر مدل در ۳۲ گیگابایت VRAM جا نشد، اندازه context را کم کنید:

```bash
CTX=2048 /opt/llama-t4/run-server.sh /opt/llama-t4/models/model.gguf
```

## اگر GPU دیده نشد

1. در خروجی `lspci` هر دو T4 باید باشند.
2. بعد از نصب درایور یک بار reboot کنید.
3. Secure Boot را خاموش کنید. ماژول این درایور امضای مخزن Ubuntu ندارد.
4. روی VMware، PCI passthrough هر دو کارت باید به همین ماشین مجازی داده شده باشد.
5. لاگ نصب: `/var/log/llama-t4-install.log`
6. لاگ کرنل: `dmesg -T | grep -iE 'nvidia|nvrm|nouveau'`

کرنل سرور باید دقیقاً `6.8.0-53-generic` باشد. ماژول NVIDIA به همان کرنل وابسته است.

## ساخت دوباره llama.cpp

CUDA و سورس داخل `/opt/llama-t4` نصب می‌شوند. بدون اینترنت:

```bash
sudo /opt/llama-t4/rebuild.sh
```

## مجوزها

درایور NVIDIA و CUDA Toolkit مطابق مجوز NVIDIA داخل پوشه `licenses/` هستند. llama.cpp تحت مجوز خودش در سورس همراه بسته است.
