# llama-t4-offline

بسته آفلاین نصب llama.cpp با GPU برای Ubuntu 24.04 و دو کارت NVIDIA Tesla T4.

مدل GGUF داخل بسته نیست.

## دانلود مستقیم

گیت‌هاب فایل بزرگ‌تر از ۲ گیگابایت را یکجا قبول نمی‌کند. فایل tar به سه بخش تقسیم شده است. هر سه را دانلود کنید:

- https://github.com/MrSaeidSeyfi/llama-t4-offline/releases/download/v1.0.0/llama-t4-offline-ubuntu24.04.tar.part00
- https://github.com/MrSaeidSeyfi/llama-t4-offline/releases/download/v1.0.0/llama-t4-offline-ubuntu24.04.tar.part01
- https://github.com/MrSaeidSeyfi/llama-t4-offline/releases/download/v1.0.0/llama-t4-offline-ubuntu24.04.tar.part02

صفحه انتشار:

https://github.com/MrSaeidSeyfi/llama-t4-offline/releases/tag/v1.0.0

بعد از دانلود هر سه بخش، در همان پوشه:

```bash
cat llama-t4-offline-ubuntu24.04.tar.part00 \
    llama-t4-offline-ubuntu24.04.tar.part01 \
    llama-t4-offline-ubuntu24.04.tar.part02 \
    > llama-t4-offline-ubuntu24.04.tar

echo "ea7806f0c92699a2af6e8683d8ba8eb30a6e5e76fa1f9a8b7c35c9a3591d3aff  llama-t4-offline-ubuntu24.04.tar" | sha256sum -c
```

## نصب روی سرور

```bash
tar -xf llama-t4-offline-ubuntu24.04.tar
cd llama-t4-offline
sudo ./install.sh
sudo reboot
sudo /opt/llama-t4/verify.sh
sudo cp /path/to/model.gguf /opt/llama-t4/models/
/opt/llama-t4/run-server.sh
```

جزئیات نصب داخل خود بسته tar است.

این مخزن اسکریپت‌های نصب را نگه می‌دارد. درایور، CUDA، و باینری‌ها در فایل‌های انتشار هستند، نه داخل تاریخچه git.
