# llama-t4-offline

بسته آفلاین نصب llama.cpp با GPU برای Ubuntu 24.04 و دو کارت NVIDIA Tesla T4.

خروجی قابل حمل، فایل `llama-t4-offline-ubuntu24.04.tar` است. مدل GGUF داخل آن نیست.

روی سرور:

```bash
tar -xf llama-t4-offline-ubuntu24.04.tar
cd llama-t4-offline
sudo ./install.sh
sudo reboot
sudo /opt/llama-t4/verify.sh
sudo cp /path/to/model.gguf /opt/llama-t4/models/
/opt/llama-t4/run-server.sh
```

جزئیات نصب، بررسی GPU، و اجرای دوکارته داخل `bundle-src/README.md` است و همان متن داخل بسته tar قرار می‌گیرد.

این مخزن اسکریپت‌های نصب را نگه می‌دارد. خود درایور، CUDA، و باینری‌های ساخته‌شده حجم زیادی دارند و داخل git نیستند.
