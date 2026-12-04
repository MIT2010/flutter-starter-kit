---
description: Simpan posisi pekerjaan supaya sesi atau akun berikutnya bisa melanjutkan (/lanjutkan)
argument-hint: "[ringkasan opsional dari user]"
---

Simpan keadaan pekerjaan proyek **{{project_name}}** sekarang. Catatan
dari user: $ARGUMENTS

1. **Kode dan graph.** Kalau ada perubahan kode di sesi ini:
   `dart run tool/verify.dart` (catat ringkasan PASS/FAIL-nya apa adanya),
   lalu `graphify update .`. Jangan commit kecuali user memintanya.

2. **Catatan STATE di Obsidian.** Tulis ulang
   `01 - Proyek/{{project_name}}/{{project_name}} - STATE.md` dengan format persis seperti di
   `docs/ai/WORKFLOW.md` ("STATE note format"): tugas terakhir, langkah
   berikutnya, keputusan terbuka, peringatan, verifikasi terakhir, plus
   branch dan tanggal di frontmatter. Timpa isi lama yang sudah tidak
   berlaku; ini catatan keadaan, bukan log. Pakai skill `humanizer` untuk
   kalimatnya.

3. **Temuan yang layak diingat lintas proyek** (bug, pola, keputusan yang
   belum jadi ADR): tulis atau tambahkan ke `14 - Engineering Journal/`
   lewat `humanizer`. Yang khusus proyek ini dan sudah final jadi ADR di
   `docs/decisions/`, bukan di vault.

4. **Konteks bersama** di `~/Documents/Claude Workspace/` (lewati dengan
   satu baris penjelasan kalau folder ini tidak ada):
   - `KONTEKS-AKTIF.md`: perbarui baris proyek ini di bagian "Sedang
     dikerjakan" (tanggal, branch, keadaan, langkah berikutnya). Ubah
     "Terakhir diperbarui". Jaga file di bawah 60 baris; buang baris yang
     sudah usang.
   - `LOG-SESI.md`: tambah satu baris di paling atas:
     `YYYY-MM-DD — {{project_name}}: <apa yang dikerjakan>; berikutnya: <langkah>`.
   - Kalau proyek ini belum ada di `PROYEK.md`, tambahkan barisnya.

5. **Laporkan** apa saja yang ditulis dan di mana, dalam beberapa baris.
