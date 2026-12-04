---
description: Review perubahan saat ini terhadap aturan arsitektur dan pola keamanan proyek
argument-hint: "[opsional: fokus atau rentang commit]"
---

Review perubahan di {{project_name}}. Fokus tambahan: $ARGUMENTS

1. Tentukan cakupan: `git status`, `git diff`, `git diff --cached` (atau
   rentang commit yang disebut user).
2. Jalankan agent `architecture-reviewer` atas cakupan itu.
3. Kalau diff menyentuh `lib/core/network/`, `lib/core/storage/`,
   `lib/app/di.dart`, fitur `auth`, atau repository yang membawa data
   sensitif, jalankan juga agent `starter-kit-security-auditor`. Dua agent
   ini boleh berjalan paralel.
4. Kalau diff mengubah UI, jalankan agent `ui-reviewer` untuk layar yang
   berubah.
5. Gabungkan hasilnya: temuan blocking dulu (file:baris, perbaikan
   minimal), lalu non-blocking, lalu satu baris kesimpulan: siap commit
   atau belum. Jangan memperbaiki apa pun sebelum user setuju.
