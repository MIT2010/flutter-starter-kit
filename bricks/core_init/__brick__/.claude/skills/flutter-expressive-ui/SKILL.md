---
name: flutter-expressive-ui
description: Pakai skill ini setiap kali membuat, mengedit, atau mereview widget, layar, atau komponen UI Flutter — baik saat user secara eksplisit minta desain yang "estetik", "modern", "menarik", "premium", maupun saat user hanya minta dibuatkan/diperbaiki suatu widget/screen tanpa menyebut kata "desain" sama sekali (misalnya "bikinin halaman login", "tambahin card produk ini", "refactor widget ini biar lebih rapi", "kok UI-nya kaku ya"). Skill ini memastikan hasil desain punya identitas visual yang ekspresif — bukan tampilan Material default yang generik — sekaligus tetap mudah dipahami dan diakses pengguna. Berlaku untuk proyek Flutter apa saja, tidak terbatas ke satu starter kit tertentu.
---

# Flutter Expressive UI

## Filosofi inti

Estetik dan mudah dipahami itu bukan trade-off — keduanya sumbu yang berbeda, dan kebingungan terjadi kalau salah satu dikorbankan demi yang lain.

Analoginya seperti rambu lalu lintas: rambu bisa dirancang indah (warna, bentuk, tipografi), tapi kalau pengendara butuh mikir 3 detik buat ngerti artinya, rambu itu gagal — walau menang lomba desain. UI yang bagus itu "terlihat menarik dulu, dimengerti dalam sepersekian detik kemudian", bukan "dimengerti pelan-pelan setelah orang terpukau". Setiap keputusan visual di bawah ini (warna, tipografi, spacing, motion) harus bisa dijawab: elemen ini bikin orang paham lebih cepat, atau cuma bikin cantik doang?

## Alur kerja: rekomendasi dulu, baru kode

Defaultnya, jangan langsung lompat ke kode. Kasih rekomendasi desain singkat dulu, karena kode itu mahal buat diubah-ubah sementara rekomendasi desain murah buat didiskusikan dan direvisi — dan user berhak ikut menyetujui arah visual sebelum implementasi dimulai, apalagi kalau mereka bukan desainer.

Kecualinya: kalau user sudah eksplisit minta kode langsung ("langsung tulis kodenya aja", "gapapa langsung code"), atau ini iterasi kecil di widget yang arah desainnya sudah disepakati sebelumnya di percakapan yang sama — dalam kasus itu boleh langsung ke kode.

Format rekomendasi (adaptasi sesuai konteks, tidak semua bagian selalu relevan):

```markdown
### Rekomendasi Desain: [nama komponen/layar]

**Mood & arah visual**: [1-2 kalimat — misal "hangat & personal, cocok untuk app journaling"]

**Palet warna**: seed color + alasan pemilihannya, peran warna kunci (primary/secondary/error/surface)

**Tipografi**: skala yang dipakai (display/headline/title/body/label) dan kenapa

**Spacing & layout**: grid dasar yang dipakai, breakpoint kalau responsive

**Komponen kunci & interaksi**: state penting (pressed/disabled/loading), catatan motion

**Checklist aksesibilitas**: poin-poin relevan dari bagian di bawah (tidak perlu semua, pilih yang relevan ke komponen ini)
```

Setelah user oke atau minta kode, baru generate widget Flutter sesuai rekomendasi itu.

## Hindari tampilan Material default yang generik

`ThemeData()` tanpa seed color menghasilkan skema ungu Material bawaan yang langsung dikenali sebagai "app yang belum di-custom". Untuk menghindarinya:

- Selalu pilih seed color yang disengaja, terkait ke identitas/konten app-nya — dan sebutkan alasannya, bukan asal comot hex code.
- Pakai `ColorScheme.fromSeed(seedColor: ...)` sebagai basis, bukan warna manual satu-satu, supaya seluruh turunan warna (surface, container, dst) tetap harmonis.
- Untuk token yang tidak dicakup Material bawaan (radius kustom, spacing scale, shadow khusus), pakai `ThemeExtension` — ini yang bikin desain terasa "custom" tanpa keluar dari sistem theming Flutter.
- Material 3 sekarang punya varian "Expressive" (bentuk lebih dinamis, tipografi lebih tegas, motion lebih hidup) — pertimbangkan ini, tapi terapkan dengan sengaja, bukan cuma nyalain `useMaterial3: true` lalu berhenti di situ.

Contoh pola token custom:

```dart
class AppSpacing extends ThemeExtension<AppSpacing> {
  const AppSpacing({required this.sm, required this.md, required this.lg});
  final double sm, md, lg;

  @override
  AppSpacing copyWith({double? sm, double? md, double? lg}) =>
      AppSpacing(sm: sm ?? this.sm, md: md ?? this.md, lg: lg ?? this.lg);

  @override
  AppSpacing lerp(ThemeExtension<AppSpacing>? other, double t) =>
      other is AppSpacing
          ? AppSpacing(
              sm: lerpDouble(sm, other.sm, t)!,
              md: lerpDouble(md, other.md, t)!,
              lg: lerpDouble(lg, other.lg, t)!)
          : this;
}

final theme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E5A4A)),
  extensions: const [AppSpacing(sm: 8, md: 16, lg: 24)],
);
```

## Skala tipografi & spacing sebagai heuristik hierarki

Hierarki visual yang jelas adalah alasan utama sebuah UI cepat dipahami. Pakai skala, jangan angka acak:

- **Tipografi**: display (layar splash/hero) → headline (judul layar) → title (judul section/card) → body (isi) → label (tombol/caption). Beda ukuran dan/atau bobot antar level harus cukup jelas terlihat sekilas, bukan cuma beda 1-2px.
- **Spacing**: pakai skala kelipatan (misal 4 / 8 / 12 / 16 / 24 / 32 / 48), bukan nilai bebas. Elemen yang berhubungan secara logis dikasih jarak lebih rapat, elemen antar-section dikasih jarak lebih renggang — jarak itu sendiri jadi sinyal pengelompokan, orang tidak perlu baca semua teks untuk tahu mana yang satu kelompok.

## Checklist aksesibilitas (konkret)

Ini bukan tambahan opsional — checklist ini bagian dari definisi "mudah dipahami", karena UI yang estetik tapi tidak bisa diakses sebagian pengguna berarti gagal di tujuan intinya.

- **Kontras warna**: teks normal minimal 4.5:1, teks besar (≥18pt regular atau ≥14pt bold) dan elemen UI grafis (ikon fungsional, border input) minimal 3:1 — standar WCAG 2.1 level AA. Cek terutama warna teks di atas warna surface/container hasil `ColorScheme.fromSeed`, karena tone tertentu bisa lolos secara estetik tapi gagal kontras.
- **Ukuran tap target**: minimal 48x48 (Flutter punya konstanta `kMinInteractiveDimension = 48.0`). Kalau app juga menyasar iOS, jangan sampai turun di bawah 44pt.
- **Semantics**: bungkus custom widget interaktif dengan `Semantics(label: ..., button: true, ...)` supaya screen reader (TalkBack/VoiceOver) bisa mengenalinya. Elemen dekoratif murni (ikon tanpa makna fungsional) di-exclude dari semantics tree lewat `ExcludeSemantics` supaya tidak bikin noise saat dibacakan.
- **Skalabilitas teks**: uji layout dengan `textScaleFactor` tinggi (1.3–2.0). Hindari container dengan `height` tetap untuk teks — pakai `Flexible`/`FittedBox`/`minLines`/`maxLines` yang sesuai supaya teks tidak ke-clip saat user membesarkan ukuran font sistem.
- **Jangan andalkan warna saja**: state penting (error, sukses, warning) selalu disertai ikon dan/atau teks, bukan cuma beda warna — sebagian pengguna buta warna atau pakai grayscale mode.
- **Motion**: hormati preferensi reduced-motion lewat `MediaQuery.of(context).disableAnimations`, sediakan versi tanpa animasi atau animasi yang lebih halus.
- **Fokus & navigasi keyboard** (khusus target web/desktop): urutan fokus harus logis mengikuti alur visual, semua elemen interaktif harus reachable lewat Tab.

## Anti-pattern yang perlu dihindari

- Layar penuh sesak tanpa penekanan visual — kalau semua elemen "diteriaki" dengan bobot yang sama, tidak ada yang benar-benar terdengar.
- Warna dekoratif kontras rendah dipakai untuk teks fungsional (caption penting, harga, status).
- Tombol icon-only tanpa tooltip atau label semantics.
- Spacing tidak konsisten — angka acak di tiap widget bukan turunan dari satu skala.
- Menyalakan Material 3 tapi tetap pakai seed color default — hasilnya tetap terasa generik walau teknisnya sudah M3.

## Dashboard, admin & layar padat data

Untuk dashboard / admin panel / analytics — kelas UI yang paling sering "berfungsi tapi kelihatan wireframe". Referensi lengkap + cara riset ulang di Obsidian: `14 - Engineering Journal/2026-08-28 Dashboard UI Patterns — Dribbble Study.md` dan checklist `Case Studies/019 - Modern Dashboard Design Playbook.md`. Riset visual dari `https://dribbble.com/search/<query>` (ganti `<query>`: `dashboard`, `data-table`, `settings-page`, `pricing-page`, `crm`, dst; `/search/shots/popular?q=<q>` untuk yang paling disukai).

**Kerangka wajib ada** (kalau salah satu hilang, hasilnya langsung terasa belum jadi):

- **App chrome**: sidebar (nav dikelompokkan, item aktif = pill aksen 12% + ikon/teks berwarna aksen, workspace switcher di atas, kartu user di bawah) + top bar (judul/breadcrumb kiri; search, date-range, notifikasi, avatar kanan).
- **Page header** di tiap layar: judul + subtitle satu baris + tombol aksi di kanan. Bukan cuma satu kata tebal.
- **Komposisi bento, bukan grid seragam**: baris KPI tile → satu chart hero (lebar) di samping panel sempit (list/donut/feed) → tabel lebar. Ukuran card divariasikan (span 3/4/6/8/12 dari grid 12 kolom mental). Grid 2×2 card kembar dengan ruang kosong di dalamnya = ciri wireframe.
- Padding dalam card lega (20–24). Jarak antar-grup (24–32) yang jadi alat hierarki utama.

**KPI / stat card**: ikon di kotak membulat ber-tint + label muted + angka besar (tabular figures) + delta sebagai pill berwarna + panah. Arah warna delta ikut makna metrik (churn turun = hijau/sukses), bukan ikut tanda. Sparkline/mini-bar kalau menambah sinyal. Border hairline **atau** satu shadow lembut alpha rendah — bukan dua-duanya, bukan yang tebal.

**Chart**: 1 warna primer + 2–4 kategorikal, konsisten di seluruh dashboard. Line = kurva halus, area gradien memudar, tanpa dot, gridline putus-putus tipis, sumbu disingkat (`1.2k`/`3M`), sedikit tick, tanpa border chart. Bar = sudut atas membulat, satu aksen / gradien halus, ada jarak antar-bar. Multi-seri wajib punya legend. Tooltip senada dengan surface sistem. Loading/empty = skeleton berbentuk chart-nya, bukan spinner.

**Tabel**: header kecil-muted sticky + caret sortable. Hover row **atau** zebra, jangan dua-duanya. Kolom pertama sering avatar + tumpukan nama/email. Status = badge. Angka rata-kanan, tabular. Kolom aksi `⋯` di ujung; checkbox di depan kalau ada bulk action. Toolbar di atas (search + filter chip + tombol Filters). Footer "1–N dari total" + paginasi.

**Warna / surface / tipografi**: kanvas neutral-dominant (nyaris putih atau nyaris hitam), card putih (light) / satu step lebih terang (dark — elevation = makin terang, bukan shadow makin tebal). Aksen dipakai hemat: aksi primer, nav aktif, seri data kunci, link, status. Container ber-tint (aksen 8–12%) untuk icon tile / row terpilih / callout. Satu family sans; tabular lining figures di semua yang numerik. Skala tipografi 4–5 tingkat yang jelas terlihat (judul halaman / judul card / body / caption / angka hero).

**Detail yang bikin terasa "jadi"**: setiap elemen interaktif punya hover state (120–200ms); satu family radius (8/12/16); satu icon set outline, satu weight; focus ring keyboard; **isi mockup/demo pakai konten yang masuk akal** — nama & angka realistis, bentuk sparkline percaya, JANGAN lorem atau angka `1234`; segmented control rentang waktu (Today/7d/30d/12m) + date-range picker kalau datanya time-series; empty state pakai ikon/ilustrasi kecil + aksi lanjutan, bukan cuma satu baris teks.

**Smell test** (satu "ya" saja = masih kelihatan wireframe): grid card kembar dengan isi kosong? judul layar cuma satu kata tebal tanpa header? chart pakai styling library default? warna aksen cuma muncul di satu badge? konten mepet pojok kiri-atas tanpa chrome? semua elemen bobotnya sama, tidak ada focal point? data placeholder?

## Struktur kode saat generate widget

- Pisahkan design tokens (warna, spacing, radius, tipografi) dari logic widget — lewat `ThemeExtension` atau file tema terpusat (misal `app_theme.dart`) — supaya konsisten dipakai ulang, bukan di-hardcode di tiap widget satu-satu.
- Kalau proyek sudah punya struktur tertentu (Clean Architecture, monorepo dengan melos, package terpisah untuk shared UI), ikuti konvensi yang sudah ada di proyek itu. Jangan asumsikan atau bikin struktur baru kalau user belum menyebutkannya — cek dulu struktur folder yang ada sebelum menambahkan file tema baru.
- Setelah kode jadi, cocokkan lagi ke checklist aksesibilitas di atas sebelum menganggap selesai — bukan langkah terpisah yang gampang kelupaan.