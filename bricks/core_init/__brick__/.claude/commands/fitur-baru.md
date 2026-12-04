---
description: Buat fitur baru lengkap (brick, logika, test, verifikasi)
argument-hint: "<nama_fitur_snake_case> <apa yang dilakukan fitur ini>"
---

Buat fitur baru di {{project_name}}: $ARGUMENTS

1. Cari di Obsidian (catatan STATE proyek dan jurnal) apakah fitur ini
   atau endpoint-nya sudah pernah dibahas. Tanyakan ke user hanya hal
   yang benar-benar tidak bisa diputuskan sendiri (bentuk response API
   yang tidak diketahui, aturan bisnis yang ambigu).
2. Serahkan ke agent `feature-scaffolder` dengan nama fitur dan
   deskripsinya. Agent itu menjalankan `mason make feature`, build_runner,
   mengisi model, repository, cubit dan page sesuai
   `docs/ai/RECIPES.md`.
3. Kalau fitur punya tampilan yang perlu dirancang (bukan sekadar daftar
   atau form standar), libatkan agent `ui-designer` untuk halaman itu.
4. Serahkan ke agent `flutter-test-writer` untuk melengkapi test cubit
   (sukses, gagal, ditutup saat request berjalan), repository, dan page.
5. Jalankan agent `architecture-reviewer` atas diff-nya, perbaiki temuan
   yang blocking.
6. `dart run tool/verify.dart` harus PASS semua, lalu `graphify update .`.
7. Laporkan file yang dibuat, ringkasan verify, dan apa yang masih perlu
   diisi user (mis. endpoint asli). Jangan commit kecuali diminta.
