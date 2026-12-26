# llama-t4-offline

بسته آفلاین نصب llama.cpp با GPU برای Ubuntu 24.04 و دو کارت NVIDIA Tesla T4.

مدل GGUF داخل بسته نیست.

فایل قابل دانلود، آرشیو رمزدار `llama-t4-offline-ubuntu24.04.7z` است. بعد از باز کردن با رمز:

```bash
7z x llama-t4-offline-ubuntu24.04.7z
tar -xf llama-t4-offline-ubuntu24.04.tar
cd llama-t4-offline
sudo ./install.sh
sudo reboot
sudo /opt/llama-t4/verify.sh
sudo cp /path/to/model.gguf /opt/llama-t4/models/
/opt/llama-t4/run-server.sh
```

جزئیات نصب داخل خود بسته tar است.

این مخزن اسکریپت‌های نصب را نگه می‌دارد. درایور، CUDA، و باینری‌ها حجم زیادی دارند و داخل git نیستند.
