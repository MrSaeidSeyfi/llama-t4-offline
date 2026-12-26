# llama-t4-offline

بسته آفلاین نصب llama.cpp با GPU برای Ubuntu 24.04 و دو کارت NVIDIA Tesla T4.

مدل GGUF داخل بسته نیست.

## دانلود

فایل رمزدار از ۲ گیگابایت بزرگ‌تر است، بنابراین در دو بخش منتشر شده است. هر دو را دانلود کنید:

- https://github.com/MrSaeidSeyfi/llama-t4-offline/releases/download/v1.0.1/llama-t4-offline-ubuntu24.04.7z.part00
- https://github.com/MrSaeidSeyfi/llama-t4-offline/releases/download/v1.0.1/llama-t4-offline-ubuntu24.04.7z.part01

صفحه انتشار:

https://github.com/MrSaeidSeyfi/llama-t4-offline/releases/tag/v1.0.1

بعد از دانلود هر دو بخش:

```bash
cat llama-t4-offline-ubuntu24.04.7z.part00 \
    llama-t4-offline-ubuntu24.04.7z.part01 \
    > llama-t4-offline-ubuntu24.04.7z

7z x llama-t4-offline-ubuntu24.04.7z
tar -xf llama-t4-offline-ubuntu24.04.tar
cd llama-t4-offline
sudo ./install.sh
```

رمز آرشیو را جداگانه وارد کنید. `7z x` رمز را می‌پرسد.

جزئیات نصب داخل خود بسته tar است.
