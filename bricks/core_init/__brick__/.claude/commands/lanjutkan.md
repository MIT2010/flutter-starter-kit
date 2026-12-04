---
description: Lanjutkan pekerjaan yang belum selesai dari sesi sebelumnya (git, PR, catatan STATE, konteks bersama)
argument-hint: "[catatan opsional, mis. nama branch atau tugas]"
---

Lanjutkan pekerjaan proyek **{{project_name}}** yang belum selesai dari
sesi sebelumnya. Jangan mengubah apa pun sebelum langkah 6. Petunjuk
tambahan dari user: $ARGUMENTS

1. **Pastikan proyeknya.** Folder kerja sesi ini harus root proyek
   {{project_name}} (ada `pubspec.yaml` dengan `name: {{project_name}}`).
   Kalau bukan, berhenti dan tanya user proyek mana yang dimaksud. Jangan
   menebak dari `KONTEKS-AKTIF.md`.

2. **Kumpulkan keadaan nyata** (sumber yang tidak bisa basi):
   - `git status`, `git branch --show-current`, `git stash list`,
     `git log --oneline -10`, dan commit yang belum di-push
     (`git log @{u}..HEAD --oneline`, kalau ada upstream).
   - Kalau ada remote GitHub dan `gh` tersedia: `gh pr list --author @me`
     dan `gh pr status`, termasuk status CI.
   - Graph: kalau `graphify-out/graph.json` tidak ada atau lebih lama dari
     commit terakhir, jalankan `graphify update .`.

3. **Baca catatan sesi sebelumnya:**
   - Baris proyek ini di `~/Documents/Claude Workspace/KONTEKS-AKTIF.md`
     dan lima entri teratas `LOG-SESI.md` yang menyebut proyek ini.
   - Catatan Obsidian `01 - Proyek/{{project_name}}/{{project_name}} - STATE.md`
     (`mcp__obsidian__vault_read`). Formatnya ada di `docs/ai/WORKFLOW.md`.
   - Memori proyek di `~/.claude/projects/<folder-proyek>/memory/`.
   Kalau salah satu tidak ada (folder Workspace tidak ada, Obsidian tidak
   terjangkau), sebutkan dalam satu baris lalu lanjut.

4. **Cocokkan.** Kalau catatan bertentangan dengan git (catatan bilang PR
   terbuka, padahal sudah di-merge; branch di catatan sudah tidak ada),
   percayai git dan sebutkan selisihnya.

5. **Laporkan** dengan singkat, dalam bahasa Indonesia:
   - Proyek dan path (satu baris).
   - Tugas terakhir.
   - Keadaan git/PR sekarang.
   - Langkah berikutnya yang tercatat.
   - Peringatan yang tercatat (mis. "jangan merge X sebelum Y").
   - Selisih catatan vs git, kalau ada.

6. **Tanya sebelum lanjut.** Kalau ada lebih dari satu pekerjaan terbuka,
   tawarkan pilihannya. Setelah user setuju, kerjakan langkah berikutnya
   dengan alur wajib di `CLAUDE.md`.
