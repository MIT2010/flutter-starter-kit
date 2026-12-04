---
description: Jalankan semua gate CI (format, analyze, test) dengan SDK dari .fvmrc
argument-hint: "[--fix] [--codegen]"
---

Jalankan `dart run tool/verify.dart $ARGUMENTS` dari root proyek.

- Kutip ringkasan PASS/FAIL apa adanya.
- Untuk setiap langkah yang FAIL: tunjukkan error yang relevan (bukan
  seluruh log), file:baris, dan penyebab yang paling mungkin.
- Kegagalan di `test/architecture/` berarti aturan proyek dilanggar:
  jelaskan aturan mana (lihat `docs/ai/INVARIANTS.md`) dan perbaikan
  kodenya. Jangan melonggarkan test-nya.
- "Building native assets failed" di Windows: path proyek atau pub cache
  mengandung spasi. Sarankan `PUB_CACHE=C:\pub-cache`.
- Jangan memperbaiki apa pun kecuali user meminta. Tawarkan perbaikannya.
