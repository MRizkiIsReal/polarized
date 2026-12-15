# Audit Fase 1–2 dan eksperimen Fase 3 pada M5 16 GB

15 Desember 2026. Basis `6714adf`, branch lokal `astra/phase-5`. Semua log di bawah berada di `bench-logs/audit-6714adf/`. Tidak ada sesi game baru. Target GPU kota ≤36 ms, 27–30 FPS render, 1% low ≥20 dan 50–60 FPS tampilan belum terukur pada build ini.

## Revisi yang diuji

| Commit | Lokasi dan temuan | Bukti |
|---|---|---|
| 3074115 | `bcpack.rs` dan `bcpack/parity.rs` meneruskan error decoder kustom. Sebelumnya ukuran tujuan salah selalu dilaporkan sebagai format yang tidak didukung. Tipe error publik kini membedakan kedua decoder. | `before.log`, `native.log`, `wine.log` |
| 2b06aed | `winmac.sh` mencari MSC di instalasi Wine yang dipakai. `repro-native.sh` memeriksa umur pustaka Unix FSR 4 dan DLL. Kedua bridge lama mendahului sumber lokal dan sudah dibangun ulang. | `signing-before.log`, `defaults-before.log`, `signing.log`, `defaults.log` |
| 96cbc22 | `metal-bridge.sh` mengisi kedalaman saat `WINMAC_AMBIENT_FAST=1` dan cache aktif bersama. Jalur tiled tetap nonaktif secara default. | `fast-before.log` gagal pada sampel 0, `cache-fast-{1,2,3}.log` identik dengan jalur tanpa cache |
| 3efaae0 | `metal/tests.rs` melepas struktur milik fixture sebelum Wine memakai ulang alamatnya. Hanya memengaruhi tes. | `rt-single.log` lulus sendiri. `before-gpu-*.log` gagal 3/3, `after-gpu-*.log` lulus 3/3 dengan filter sama. `gpu-final.log` juga mencakup konversi 72 shader |
| 6d224b2 | `play-m5.sh`, `play-main-mac.sh`, `launcher/{Launch,App}.swift` mematikan RT untuk profil M5 dan GUI ≤16 GiB, termasuk pilihan lama. | `defaults-off.log`, `swift-test.log`, `gui.log` |
| 2d3a85d, bf6831a | `metal/mod.rs`, `score-window.py`, `score-compute.py` mencatat interval present, membaca nama program pada log ANSI dan membuang identitas lama ketika handle digunakan lagi. | `score-window.log`, `compute-before.log`, `compute.log` |
| 243f471 | `metal-bridge.sh`, `tools/metal/ambient/run.sh` menguji dua iterasi sekaligus pada loop 12 sampel tanpa mengurangi jumlah sampel. | `shade-final-{1,2,3}.log` |

`RAYS=0` eksplisit kini mengalahkan override RT. Kedua builder, structure views dan paket replacement dinonaktifkan. `WINMAC_RAY_SKIP=resolve,activate,shadow` melewati tiga kategori yang dikenali penerjemah. Nilai `all` sendiri masih menyisakan shadow. Ambient estimate tetap dipakai. Periksa pantulan, bayangan lokal dan HP pada sesi visual berikutnya. Jalur umum untuk Mac lebih besar tetap mendukung RT. Profil 16gb dari tag lokal v0.1.6 dan seluruh nilai aktif pada set M5 cocok. FSR 4 Lite dan XMA tuned dipilih oleh play-m5, GUI tetap memakai default upscaler miliknya.

## Pengukuran shader sintetis

Apple M5, 1120×624. Tiga proses per variasi, 21 pasang A/B berselang-seling per adegan per proses. Angka berikut median dari tiga median waktu GPU untuk `ambient_raise` saja, dalam mikrodetik. Satu variabel berubah, `WINMAC_METAL_AMBIENT_SHADE_UNROLL=1` (default mati). Jalankan `sh tools/metal/ambient/run.sh cached-pairs` untuk mengulang.

| Adegan | Awal | Dua iterasi | Perubahan waktu |
|---|---:|---:|---:|
| Bidang dekat | 2727,5 | 2578,1 | −5,5% |
| Kedalaman terputus dan langit | 488,8 | 488,3 | −0,1% |
| Cahaya jarang | 487,9 | 489,6 | +0,3% |
| Punggung permukaan berdekatan | 2136,1 | 1946,1 | −8,9% |

Semua perbandingan gambar menghasilkan 0 piksel RGB9E5 berbeda dari 698.880 dan error titik 0. Penghematan terbesar pada median ini 0,190 ms per dispatch. Grup 16×48 tetap mati karena biaya shading adegan 0 naik 16% (`cached-groups-*.log`). Eksperimen membuka semua 12 iterasi mengubah 49 piksel pada adegan 3 dan ditolak (`tryshade.log`). Tidak ada perubahan skala render, density, jarak pandang, atau batas memori.

## Verifikasi lokal

`cargo xtask policy` gagal pada dua kondisi yang sudah ada di `6714adf` (`policy.log`). Ukuran `tools/macos/metal-bridge.sh` naik dari 534.827 menjadi 535.303 byte dengan batas 524.288 byte. `tools/macos/tests/Maintenance.swift` belum masuk daftar izin. Pemeriksaan aset tetap berlaku. Build lokal lulus, gerbang distribusi belum lulus.

- `native-final.log` mencatat 449 lulus dan 12 diabaikan. `wine-final.log` mencatat 171 lulus dan 3 diabaikan. Keduanya tanpa kegagalan. Rangkaian yang juga memuat winmac-formats saat revisi BCPack mencatat 530 dan 252 lulus.
- DirectStorage pada zlib-rs dan miniz masing-masing 27 lulus, 1 diabaikan. Cargo.lock mengunci zlib-rs 0.6.9. Angka percepatan BCPack 2× dan pengurangan stutter audio belum terbukti di game.
- `gpu-final.log` mencatat 82 lulus dan 2 benchmark manual diabaikan sebelum eksperimen terakhir. Kedua bridge dibangun ulang lagi sesudahnya. MSC wajib x86_64 lulus 4/4 (`msc-final.log`). FSR Lite lulus pada 1280×720 dan 1120×624 menuju 1080p (`smoke.log`, `fsr-balanced.log`). Tes motion dan history lulus. Release `winmac.exe --version` menampilkan 0.1.1, versi workspace fork.
- Log lama `cam-run1.log` dan `cam-fg0.log` memakai MetalFX temporal, konfigurasi berbeda, tanpa timestamp per encoder. `historical.log` hanya merangkum detik 120–145. Keduanya tidak bisa mengukur efek revisi ini. Tidak tersedia ranking lima pipeline kota atau video pembanding.

## Pengambilan data berikutnya

Dari root repo, gunakan lokasi executable sendiri. Untuk sesi profil terpisah, pilih adegan kota setelah shader hangat. Profil memecah encoder sehingga waktunya tidak digunakan untuk menilai FPS.

```sh
WINMAC_METAL_GPU_TIMES=2 WINMAC_METAL_GPU_TIMES_ROWS=600 WINMAC_PROGRAM_NAMES=1 \
  tools/macos/play-m5.sh "/path/to/game.exe" 2>&1 | tee "bench-logs/city-$(date +%Y%m%d-%H%M%S).log"
tools/macos/score-compute.py --top 5 --reports 5 --details bench-logs/city-*.log
```

Untuk benchmark terpisah, jalankan tiga pasangan dengan rute sama, FG mati dan hanya opsi unroll yang berubah. Gunakan 0 lalu 1. Sesuaikan jendela detik dengan waktu tiba di lokasi yang sama.

```sh
WINMAC_METAL_FRAME_TIMES=1 WINMAC_METALFX_FG=0 WINMAC_FG_MODE=0 WINMAC_METAL_AMBIENT_SHADE_UNROLL=0 \
  tools/macos/play-m5.sh "/path/to/game.exe" 2>&1 | tee "bench-logs/render-$(date +%Y%m%d-%H%M%S).log"
tools/macos/score-window.py 120 180 bench-logs/render-*.log
```

`WINMAC_METAL_FRAME_TIMES` mati secara default. 1% low dihitung dari kebalikan rata-rata 1% interval present game terlama, minimal 100 sampel. P99 mengukur interval present game. GPU p99, waktu layar aktual setelah FG dan latensi input membutuhkan pengukuran lain.

## Lanjutan Fase 3 dan GUI ala Vodka (15 Desember 2026)

| Commit | Perubahan | Verifikasi lokal |
|---|---|---|
| `4f0a711` | Backport `WinMac 6fc2810`: hash halaman tekstur Metal 8-lane ILP di `crates/winmac-gpu/src/metal/texture.rs` | `test-wine.sh -p winmac-gpu -- page_hash_keeps_its_markers` lulus |
| `51f3cff`, `bbbb7b3` | Backport `WinMac faad896`: `WINMAC_PACKET_WINDOW=1` (opt-in, default mati) memperlebar batas gabung batch Metal dari 56.000 ke 88.000 word saat antrean menumpuk (`crates/winmac-gpu/src/metal/queue.rs`) | `backlog_window_only_expands_for_ready_batches` lulus |
| `c2ce278` | Backport `WinMac 4d93595`: `WINMAC_TRIM_DEFER=1` (opt-in, default mati) menunda cek mip cache saat submit bila lock sibuk hingga 3 kali (`crates/winmac-gpu/src/mips.rs`) | `a_successful_trim_resets_the_deferral_count` lulus |
| `4b365a9` | Tambah `WINMAC_METAL_AF_MIN=2..16` (opt-in, default mati) di `crates/winmac-gpu/src/descriptor/metal.rs` untuk lantai anisotropic filtering sampler trilinear/anisotropik non-komparasi (sampler shadow/point tetap utuh) | `af_min_floor_lifts_only_non_comparison_trilinear_and_anisotropic_samplers` lulus |
| `6ae3995` | Perombakan GUI macOS `WinMac.app` mengikuti arsitektur dan sistem token desain `vodka` (`Ember`, `Obsidian`, `Paper`, `Zinc`, `Chalk`, `Ink`), rail kiri 5 tab (`Play`, `Settings` dengan sub-tab, `Saves`, `System`, `Logs`), Facts Bar, Quick Graphics + 3 preset M5 16 GB Series S (`Performance`, `Balanced (M5)`, `Quality (Series S)`), bottom Action Bar persisten, serta ekspos switch Fase 3 (`WINMAC_METAL_AF_MIN`, `WINMAC_METAL_AMBIENT_SHADE_UNROLL`, `WINMAC_PACKET_WINDOW`, `WINMAC_TRIM_DEFER`) | `Build Launcher.command`, `codesign --verify --strict`, `lipo -verify_arch arm64`, `tests/Launcher.swift`, dan 19/19 `tests/Maintenance.swift` lulus |

Suite pasca-perubahan:
- `cargo test -p winmac-shader -p winmac-core -p winmac-game`: 449 lulus, 0 gagal, 12 diabaikan.
- `tools/macos/test-wine.sh -p winmac -p winmac-loader -p winmac-game`: 171 lulus, 0 gagal, 3 diabaikan.
- `WinMac.app`: build arm64 + ad-hoc codesign lulus di Swift 6.4.2 / SDK 27.2.
- Belum ada sesi gameplay baru dengan executable `.exe`, sehingga metrik FPS kota, 1% low, dan status `B1`–`B11` tetap `OPEN` sampai uji runtime dilakukan.
