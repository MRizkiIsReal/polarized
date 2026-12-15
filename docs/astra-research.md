# Astra Research — `polarized` di Apple M5 16 GB (Fase 0)

Dokumen ini menyatukan seluruh bukti terverifikasi dari Task 2–9 ditambah verifikasi ulang langsung atas log non-game kepala di `/Users/mhariririzkihabibi/Desktop/myownbuild/phase-logs/`. Fase 0 berarti riset dan rencana saja. Tidak ada build, tidak ada perubahan repo, tidak ada run game.

Konvensi rujukan:

- `P:` = `polarized` (`MRizkiIsReal/polarized`) pada commit **`6feb802`** (`6feb8023ecaa5313922c4a32e65d34a1e31fcb49`). Nomor baris berlaku untuk `git show 6feb802:<path>`. Working tree kepala saat sintesis ini sudah berada di branch `astra/phase-1` (HEAD `0e496f4`), jadi nomor baris `P:` tidak berlaku untuk HEAD itu.
- `W:` = `references/WinMac` (`sahib453/WinMac`) pada **`781f76d`** (`v0.1.6`).
- `V:` = `references/vodka` (`skuza-oss/vodka`) pada **`8ae22b0`** (`v0.7.3`).
- `C:` = `context.md` (berkas lepas, tanpa hash).
- `L:` = `phase-logs/` (log non-game kepala, READ-ONLY).
- Nomor issue/PR selalu ditulis lengkap per repo: `skuza-oss/vodka#<n>`, `larpcity/larp#<n>`, `sahib453/WinMac#<n>`, `iceboerg00/larp-amd#<n>`. Bila sebuah tabel memakai kolom `repo asal`, nomor `#<n>` di baris itu mengikuti repo pada kolom tersebut.
- Label bukti: **fakta terverifikasi** (kode, git, log, dokumen primer), **`HIPOTESIS`** (dugaan yang belum diuji), **`BELUM TERUKUR`** (metrik runtime yang belum diambil), **`TIDAK TERVERIFIKASI`** (tidak ada bukti primer yang bisa dicek).

---

## 1. Ringkasan Eksekutif, Batas Cakupan Fase 0 & Verifikasi Klaim `context.md`

### 1.1 Ringkasan eksekutif

1. **Basis fork lebih rumit dari yang ditulis `context.md`.** `git merge-base --all HEAD upstream/main` di `polarized` menghasilkan dua basis, `1f59afa` dan `6d9fb03`. Commit `d08a11c` bukan ancestor `upstream/main` karena WinMac menulis ulang lima commit (`067373c`, `0d41c9e`, `2ed0f57`, `fdf8611`, `a9459a9`). Sejak `d08a11c` ada **98 commit** WinMac sampai `781f76d` (`v0.1.6`).
2. **`vodka` sudah bergeser ke `v0.7.3` (`8ae22b0`).** Seluruh kandidat shader (`shaders/`, `crates/larp-shader`) tidak berubah antara `v0.7.2` dan `v0.7.3`. Banyak kandidat yang disebut "fitur v0.6–v0.7.2" ternyata jauh lebih tua (base `ce75e9b`, `v0.3.0`, `v0.4.14`, `v0.5.3`).
3. **Tiga nomor salah rujuk** wajib dipisah: `skuza-oss/vodka#1544` (descriptor cleanup) ≠ `larpcity/larp#1544` (scratch `dstorage`); accounting plain read = `larpcity/larp#339`; `skuza-oss/vodka#720` (issue shadow kotak hitam) ≠ `iceboerg00/larp-amd#720` (water invalid-ray).
4. **Klaim penyebab bug HP/kamera di `context.md` §5 sebagian besar salah alamat.** `LAZY_TARGETS`, `UNZERO_RT`, `NARROW_BARRIERS` default mati. `EVICT_HEAP_UAV` hanya hidup di jalur host D3D12, bukan Metal. Mekanisme yang punya bukti kode adalah `WINMAC_ALPHA_LIGHT=0` (volume cahaya alpha dinolkan), `WINMAC_AMBIENT_FLOOR=0.1` (kode default 0.3), remake RT tanpa isi di bawah `RT_COMPRESS`, resolve MSAA dan copy yang dibuang, serta flag reset MetalFX/MVFG yang bergantung pada title.
5. **B6 punya temuan kode baru yang lebih langsung:** shadow ray lampu lokal dilewati secara default (`WINMAC_RAY_SKIP=activate,shadow`), depth bounds diabaikan, depth bias D24→`Depth32Float_Stencil8` bergeser.
6. **Belum ada satu pun angka gameplay.** Executable game belum ada. Semua 30 skenario baseline `BELUM TERUKUR`. Yang sudah terukur hanya baseline non-game di M5 (tes unit host/Wine/GPU, uji MSC, fixture compute GPU, benchmark sintetik refresh tekstur) dan probe kapabilitas perangkat.
7. **Persentase `77% / 82% / 85%` dan proyeksi `70% → 83–87%` di `context.md` BUKAN bukti dan BUKAN kriteria kelulusan.** Kriteria lulus di dokumen ini hanya angka terukur relatif terhadap baseline nyata (lihat §9).

### 1.2 Batas cakupan Fase 0

- Repo `polarized` dan `references/*` dibaca saja. Tidak ada berkas yang ditulis di dalamnya.
- Log `phase-logs/` milik kepala dibaca saja (READ-ONLY).
- Audit Opsi A vs Opsi B tidak diulang. Keputusan Opsi A tetap.
- Tidak ada blok kode utuh yang disalin. Rujukan memakai `repo:path:baris` + hash + tautan primer.
- Rencana build F1–F5 di §9 adalah rencana. Eksekusi dilakukan kepala.

### 1.3 Tabel verifikasi klaim `context.md`

| # | klaim `context.md` | status | bukti singkat | sumber |
|---:|---|---|---|---|
| 1 | `vodka` HEAD `389813d`, tag `v0.7.2` di `eeb86ae` (`C:11`) | **BERGESER** | HEAD remote dan lokal = `8ae22b0` = tag `v0.7.3`; `eeb86ae..8ae22b0` = `389813d` (CI saja) + `8ae22b0` (rilis) | T3 §1, T4 §1.1 |
| 2 | `polarized` HEAD `6feb802` (`C:10`) | **BENAR** (untuk Fase 0) | `git log -1` = `6feb802` pada `astra/phase-0`; kini kepala bekerja di `astra/phase-1` | T2 §2.2, T4 |
| 3 | `polarized` fork `sahib453/WinMac` "hingga `d08a11c`" | **BERGESER** | merge-base `1f59afa` + `6d9fb03`; `d08a11c` bukan ancestor `upstream/main` (exit 1), kembarannya `a9459a9` | T2 §2.3 |
| 4 | `polarized` dan `vodka` "tidak berbagi common git ancestor" | **TIDAK TERVERIFIKASI** | Tidak diaudit ulang | T4 §5 butir 10 |
| 5 | LOC per crate (`C:35-47`) | **TIDAK TERVERIFIKASI** | Tidak diaudit ulang | T4 §5 butir 10 |
| 6 | `shaders/replace` 72 vs 109, 37 ekstra | **BENAR** (jumlah) | `P:` 8 + 64 di `rt/` = 72; `V:` 109 | T4 §1.1 |
| 7 | `polarized` = "subset murni" `vodka` | **SALAH** | 72/72 HLSL beda hash; turunan `vodka` `v0.6.3` (`b419376`) + adaptasi heap Metal | T4 §1.1, §3.1 |
| 8 | Judul §2.5 "fitur v0.6–v0.7.2 yang belum ada" | **BERGESER** | `pairs.rs`/`sites.rs` dari `ce75e9b`, f16native `v0.3.0`, `CB_SHADER_MASK` `v0.5.3`, deflate/opus `v0.4.14`, 34/37 HLSL sejak `v0.1.0` | T4 §1.1 |
| 9 | `pairs.rs` 1.195 LOC 32-lane memperbaiki partikel berkedip | **BENAR** | `V:crates/larp-shader/src/emit/bitcode/pairs.rs` 1195 baris; `V:CHANGELOG.md:157` | T4 1b |
| 10 | `pairs.rs` memperbaiki "shadow kotak" | **TIDAK TERVERIFIKASI** | Tidak ada di kode maupun CHANGELOG; grep `shadow` di `pairs.rs` 0 hit | T4 1b, T8 K18 |
| 11 | `PS_CB_SHADER_MASK` `0x13c` di `native.rs:108`, `emit/lower.rs:540-564` | **BENAR** | `V:crates/larp-shader/src/native.rs:108`, `V:crates/larp-shader/src/emit/lower.rs:539-564` (`cde79c7`) | T4 1c |
| 12 | Absennya `CB_SHADER_MASK` menyebabkan HP gelap | **TIDAK TERVERIFIKASI** | Absen di `P:` terbukti (grep 0 hit); kausalitas belum | T4 §3.4, T8 K16 |
| 13 | f16native 19–24 op vs 43 op | **BENAR** (43 op) / **TIDAK TERVERIFIKASI** (19–24) | `V:crates/larp-shader/src/emit/f16native.rs:1-8` | T4 1d |
| 14 | Promoted bindings: GPU busy −13–15 %, hemat ~600 MiB | **TIDAK TERVERIFIKASI** | Klaim rilis, tidak ada di kode | T4 1k |
| 15 | `barriers.rs` 2.957 LOC | **BERGESER** | 2.957 di `eeb86ae`, 3.248 di `8ae22b0` | T4 2a |
| 16 | `detile_gpu.rs` 742 LOC | **BERGESER** | 742 di `eeb86ae`, 1.158 di `8ae22b0` (+scratch pool `skuza-oss/vodka#1310`) | T4 2d |
| 17 | `cardmem.rs` Level 4 + lepas spare heap 1 s | **BERGESER** | Level 4 di `cardmem.rs:334`; spare heap di `V:crates/larp-gpu/src/heaps.rs:68` (5 s) dan `:70` (1 s hanya saat over budget) | T4 3a |
| 18 | `pager.rs:517` returned-page cap 64 MiB | **BERGESER** | `keep_mb` arena `V:crates/larp-gpu/src/pager.rs:515-518`, `limit = 0` di `:603` | T4 3b |
| 19 | Accounting uncompressed reads = `#1544` | **BERGESER** (salah rujuk) | Accounting plain read = `larpcity/larp#339` (`V:crates/larp-hle/src/modules/dstorage.rs:946-950`); `larpcity/larp#1544` = reuse scratch; `skuza-oss/vodka#1544` = descriptor cleanup D3D12 | T3 §2, T4 3e |
| 20 | Invalid-ray `#720` | **BERGESER** (salah rujuk) | `iceboerg00/larp-amd#720` (water) ≠ `skuza-oss/vodka#720` (issue shadow kotak hitam, terbuka) | T3 §2 |
| 21 | `inflate_cache` dibatasi 64–128 MiB | **BERGESER** | Default 192 MiB untuk RAM 15–23 GiB (`V:crates/larp-hle/src/modules/dstorage/inflate_cache.rs:71-78`); 64–128 MiB perlu override | T4 §1.3 F1.4 |
| 22 | Cross-compile C ke `x86_64-pc-windows-gnu` (mingw) | **BERGESER** | Target build `polarized` = `x86_64-pc-windows-gnullvm` (`P:.cargo/config.toml`, `tools/macos/gnullvm-cc.sh`) | T4 §1.3 |
| 23 | PortWatch "93,6 % Playable" | **SALAH makna** / **BERGESER** angka | Snapshot `L:community.json`: `lab.score 93.3` adalah skor lab, **bukan persen playable**; fraksi laporan berjalan = `worksShare 0.94` | §4.3 |
| 24 | PortWatch rata-rata 33,6 FPS | **BERGESER** | `builds.vodka.gta.fps 34.2`, agregat lintas GPU, referensi `RTX 4070 / Ryzen 7 7700X-class PC at 1440p upscaled to 4K` | §4.3 |
| 25 | Graphical Fidelity 77 % | **BERGESER** | `gta.render 0.76` | §4.3 |
| 26 | 7,7 GB VRAM + 11 GB RAM | **BERGESER** | `vramGb 7.6`, `ramGb 11` | §4.3 |
| 27 | Bandwidth M5 153 GB/s | **BENAR** | Apple Newsroom M5 | T5 §1 |
| 28 | `recommendedMaxWorkingSetSize` ≈ 10,7–11,5 GiB | **BERGESER** | `L:device.log` = 12713115648 B = 11,84 GiB | T6 C5, T8 |
| 29 | Budget Metal 45 % = 7,2 GiB ditetapkan `repro-native.sh` | **BENAR** (angka) / **BERGESER** (lokasi) | `P:tools/macos/play-main-mac.sh:107-108`; `repro-native.sh:19-20` hanya komentar | T7 §5 |
| 30 | Render 1080p Balanced 58 % = `1120×624` | **BENAR** (kode + aritmetika) | `P:apps/winmac/src/hooks.rs:355-365,412-417`; tes unit belum dijalankan; terkunci hash exe `b99f876b…` | T9 §1.6 |
| 31 | ~22 FPS native / ~45 ms GPU-bound, ~70 % playable | **TIDAK TERVERIFIKASI** | Tidak ada log gameplay | T9 |
| 32 | `mvfg3x` +33 ms latency; `mvfg2x` −8–10 ms; +3,4 ms GPU/batch | **TIDAK TERVERIFIKASI** | Tidak ada instrumen input→present; `BELUM TERUKUR` | T6 C4, T9 |
| 33 | Frame gen default = `mvfg3x` | **BERGESER** | Default launcher `WINMAC_METALFX_FG=1` (MetalFX); `WINMAC_FG_MODE` tidak diset | T7 §5 |
| 34 | "Preset biasa user" `DRAW_SCALE 0.5`, `CROWD/TRAFFIC 0.25` | **BERGESER** | Itu contoh README (`P:README.md:22-23`); default launcher 0.7 / 0.5 / 0.5 (`P:tools/macos/play-main-mac.sh:91-92`) | T7 §0 |
| 35 | Opsi Naik 1 `DRAW_SCALE 0.70`, `CROWD/TRAFFIC 0.40` | **SALAH** (sebagai kenaikan) | Sama dengan atau lebih rendah dari default launcher | T7 §0 |
| 36 | Culling = `DRAW_SCALE` | **SALAH** | `DRAW_SCALE` mengubah satu skalar jarak detail title (`P:crates/winmac-hle/src/population.rs:12-18`); culling meshlet/HiZ diatur `DRAIN_BEFORE`/`CONSERVATIVE_HIZ` | T7 §5 |
| 37 | Preset menghilangkan post-FX (B10) | **SALAH** | Semua post-FX aktif default; strip hanya bila `=0` (`P:crates/winmac-gpu/src/shader_cache.rs:759-774`) | T7 §5 |
| 38 | `WINMAC_ALPHA_LIGHT=0` di `play-main-mac.sh:68`, komentar `alpha_light.rs:28` | **BENAR** | `P:tools/macos/play-main-mac.sh:68`; teks di `P:crates/winmac-gpu/src/alpha_light.rs:27-28` | T7, T8 K1/K2 |
| 39 | `ALPHA_LIGHT=0` membuat layar HP gelap total | **TIDAK TERVERIFIKASI** | Pass hanya menyasar volume `CS_SpatialFilterAlpha`; tidak diketahui apakah layar HP disampel dari volume itu | T8 K3 |
| 40 | `AMBIENT_FLOOR=0.1` ikut menggelapkan interior | **BENAR** (nilai) / **BERGESER** (mekanisme) | Launcher 0.1 vs kode 0.3 (`P:crates/winmac-gpu/src/ambient_estimate_set.rs:106-107`) | T7 §0, T8 K4 |
| 41 | `LAZY_TARGETS`, `UNZERO_RT`, `NARROW_BARRIERS` aktif di jalur user | **SALAH** | Default mati di kode dan tidak diset launcher | T7 §0, T8 K7 |
| 42 | `lazy_targets_enabled()` di `descriptor/metal.rs:2668` | **BERGESER** | Definisi `P:crates/winmac-gpu/src/metal/texture.rs:1697-1710`; `:2668` hanya pemanggil | T8 K5 |
| 43 | `EVICT_HEAP_UAV=1` aktif di `16gb.txt` | **BENAR** | `P:tools/macos/sets/16gb.txt:20` (hanya bila `WINMAC_SET=16gb`) | T7, T8 K8 |
| 44 | `EVICT_HEAP_UAV` membuat SRV RTT null di Metal | **SALAH** | Satu-satunya pemakai `P:crates/winmac-gpu/src/descriptor/host.rs:2851` (host D3D12); Metal mematikan host | T8 K9 |
| 45 | `UNZERO_RT` membawa sampah memori Metal | **SALAH** | Hanya melewati zero-fill memori CPU guest (`P:crates/winmac-gpu/src/resource.rs:802-826`) | T8 K10 |
| 46 | `NARROW_BARRIERS` menyebabkan null view | **SALAH** (null view) / hazard **TIDAK TERVERIFIKASI** | Title memakai barrier group yang selalu global | T8 K11 |
| 47 | `list/metal.rs` belum punya tracking depth/color copy | **BERGESER** | Ada sinkron depth twin (`P:crates/winmac-gpu/src/list/metal.rs:2397-2422`); celah lain: resolve MSAA dibuang, copy dibuang, occlusion selalu lolos | T8 K12 |
| 48 | MetalFX/MVFG tidak mereset history, lokasi `native_metal.rs` | **BERGESER** | `native_metal.rs` tanpa kode MetalFX/MVFG; reset mengikuti bit title (`P:tools/macos/metal-bridge.sh:7325,7491,7597,3558,3943`) | T6 C1, T8 K14 |
| 49 | HUD composite `PRESENT_COMPOSITE` aktif di Series S | **BENAR** | `P:tools/macos/play-main-mac.sh:96`, `P:crates/winmac-gpu/src/composite.rs:17-27` | T6 C2, T8 K15 |
| 50 | Composite + `AMBIENT=estimate` membuat eksposur berkedip | **TIDAK TERVERIFIKASI** | Blend overlay terjadi sesudah lighting/eksposur | T8 K15 |
| 51 | Input temporal mencakup disocclusion mask | **BERGESER** | `MTLFXTemporalScaler` tidak menerima disocclusion mask terpisah; MVFG pakai depth + MV + `mvfg_cut_check` | T6 C3 |
| 52 | Metal tanpa `DepthBoundsTest` | **BENAR** | `P:docs/macos.md:221`; pipeline Metal tidak membaca `depth_bounds` | T8 K17 |
| 53 | `WINMAC_CONSOLE=series-x` terlarang di 16 GB (OOM) | **TIDAK TERVERIFIKASI** | Hanya "Series X not tested" (`P:README.md:95`) | T7 §5 |
| 54 | Frame reset menahan 1,4–1,8 GiB (`metal/governor.rs:36`) | **BENAR** | `P:crates/winmac-gpu/src/metal/governor.rs:33-39`, `RESET_ROOM` 1,5 GiB `:64` | T4 §3.7 |
| 55 | Toolchain Rust "1.88" | **BERGESER** | `1.88` = MSRV (`P:Cargo.toml:10`); toolchain terpasang `1.98.1` (`P:rust-toolchain.toml`) | T7 §8.4 |
| 56 | ~4.200 program shader | **BENAR** sebagai kutipan dokumen | `P:README.md:198`, `P:docs/tuning.md:127`; angka runtime M5 `TIDAK TERVERIFIKASI` | T8 #16 |
| 57 | Tes A/B `C:220-236` mengisolasi bug HP/kamera | **BERGESER** | Empat variabelnya sudah mati atau no-op di Metal; kedua tes berubah banyak variabel sekaligus | T8 §1.3 butir 6 |
| 58 | Proyeksi playability `70 % → 83–87 %` dan target fase `77 % / 82 % / 85 %` | **TIDAK TERVERIFIKASI** | Tidak ada metodologi atau data. **Bukan bukti dan bukan kriteria kelulusan** | sintesis |
| 59 | Proyeksi native 26–30 FPS, 1 % low 20–24 FPS, hitch −40–65 % | **TIDAK TERVERIFIKASI** (`HIPOTESIS`) | Baseline belum ada | T9 |

---

## 2. Audit `sahib453/WinMac` (`v0.1.6` & Remote Terbaru) vs `polarized` (Task 2)

### 2.1 Cakupan riset web (GitHub REST, pagination penuh, `state=all`)

- `branches`: 1 halaman, 1 branch (`main` @ `781f76d`).
- `tags`: 1 halaman, 7 tag (`v0.1.0`–`v0.1.6`). `releases`: 7 rilis.
- `commits?sha=main`: 2 halaman, 119 commit. Tidak ada commit lebih baru dari `781f76d`.
- `issues?state=all`: 116 item (23 issue murni + 93 PR). `pulls?state=all`: 93 PR (57 open, 18 merged, 18 closed-unmerged). Komentar diperiksa: 80.
- Rilis [`v0.1.6`](https://github.com/sahib453/WinMac/releases/tag/v0.1.6) terbit `2026-12-14T19:59:27Z`, aset `WinMac-v0.1.6-macOS-arm64.zip`. Changelog [`v0.1.5...v0.1.6`](https://github.com/sahib453/WinMac/compare/v0.1.5...v0.1.6): editable PC controls (`controls.ini`, editor di `WinMac.app`), layout Xbox (`WINMAC_KEYMAP=xbox`), syarat Apple Silicon + macOS 15+ + 16 GB RAM + GPTK (~15 GB disk, ~1 jam build pertama), build ad-hoc signed dan tidak dinotarisasi.

Issue dan PR penting `sahib453/WinMac` (status pada snapshot Task 2):

| nomor | status | isi | ID bug |
|---|---|---|---|
| `sahib453/WinMac#118` | open (pasca-`v0.1.6`) | Adapter FSR 4 abort di macOS 27.2.1: `_MFXTemporalScalingEffectBBR` hanya punya `depthReversed`/`setDepthReversed:`, bukan `isDepthReversed` | `B25` |
| `sahib453/WinMac#117` | open | `WINMAC_AMBIENT=estimate` menggelapkan area teduh bila tidak ada langit di frame; launcher tidak menyertakan tracing shader `shaders/replace/rt` saat `RAYS=0` | `B32` (terkait `B1`) |
| `sahib453/WinMac#105` | open | Pola checkerboard pada material (lantai, kayu, kaca) di Native Metal; 3 komentar mengarah ke sisi GPU/mip halus | `B26` (terkait `B10`) |
| `sahib453/WinMac#87` | open | Kaca interior menyala putih saat `RAYS=0` + MetalFX FG; hilang dengan `WINMAC_METAL_RT=only` | `B27` (terkait `B10`) |
| `sahib453/WinMac#39` | open | Sample-mask dithered LOD/rambut (method `0x470`) diabaikan di `list.rs` → screen-door | `B28` |
| `sahib453/WinMac#49`, `#50` | open | Audio stutter saat mengemudi, latensi 60–70 ms di M5 16 GB; komentar rujuk `6228e31`, `9bda825` | `B31` (terkait `B11`) |
| `sahib453/WinMac#52` | open | Regresi `v0.1.2`: bump versi `Cargo.lock` mengganti kunci shader cache; diperbaiki `ba9a910`, pelapor mengonfirmasi membaik | `B29` |
| `sahib453/WinMac#29` | closed | Stall upscale temporal pertama 879–1014 ms; diperbaiki `47ee61d` | `B11` |
| `sahib453/WinMac#20` | open | Compute pipeline mendominasi GPU time (`WINMAC_METAL_GPU_TIMES=1`) | `B33` (terkait `B7`) |
| `sahib453/WinMac#7` | open | Base M5 16 GB menyentuh 12,1 GiB / 3–8 fps setelah ~45 menit transisi misi | `B30` (terkait `B11`) |
| `sahib453/WinMac#120` | PR open (`8f83954`, refs `#28`) | Backoff governor scan kosong, simpan detail fault MetalFX | — |
| `sahib453/WinMac#119` | PR open (`bfb8981`, refs `#20`) | Pisahkan timing compute campuran, ranking dispatch | `B33` |
| `sahib453/WinMac#116` | PR open (`58ced10`, refs `#26`) | Profil opt-in 720p untuk GPU Apple 7/8 | — |
| `sahib453/WinMac#115` | PR open (`c8074bd`) | Memori Metal (`MTL 1G/7.2G`) di HUD FPS | — |
| `sahib453/WinMac#114` | PR open (`2ff34aa`) | `WINMAC_METAL_STRAND_OPT=1` untuk 3 shader `CS_InterpolateStrands` | — |
| `sahib453/WinMac#113` | PR open (`7f8ec48`) | Versi/commit/branch di judul jendela | — |
| `sahib453/WinMac#112` | PR open (`27d09fe`) | Batasi primitive count mesh shader ke lane aktif | — |
| `sahib453/WinMac#111` | PR open (`1100839`, refs `#50`) | Buffering adaptif spatial audio | `B31` |
| `sahib453/WinMac#106` | PR open (`490d50c`, fixes `#94`) | `WINMAC_SKIP_CPU_CHECK` di launcher | — |
| `sahib453/WinMac#21`, `#23`, `#31`, `#38`, `#41`, `#45`, `#46`, `#51` | PR open | `#21` fiturnya sudah masuk lewat `781f76d`; `#23` `WINMAC_MODS_DIR` | — |
| 18 PR closed-unmerged: `#2`, `#3`, `#8`, `#10`–`#16`, `#18`, `#19`, `#47`, `#48`, `#53`, `#54`, `#60`, `#62` | closed | Digantikan commit langsung atau eksperimen batal (`#47` glass, `#60` density shadow blur, `#62` HairOnly SIMD exchange) | — |

### 2.2 Audit git lokal READ-ONLY

- `polarized` `refs/remotes`: `upstream/main` → `781f76d` (`2026-12-15 01:38:13 +0530`); `origin/main` → `6feb802` (`2026-12-14 09:19:25 +0700`).
- Tag identik di `polarized` dan `WinMac`: `v0.1.0` (`09a35ce`), `v0.1.1` (`e592ca0`), `v0.1.2` (`5019d33`), `v0.1.3` (`da03a42`), `v0.1.4` (`91a9541`), `v0.1.5` (`04b09b8`), `v0.1.6` (`8d8286f`). Tag GitHub bertipe annotated, jadi hash tag berbeda dari commit yang ditunjuk.
- `git log --oneline upstream/main..HEAD` di `polarized`: **35 commit lokal** di atas `1f59afa`/`d08a11c`, antara lain `6996031` (MVFG + low latency), `90571df` (telemetri fase 0), `c0eacf8` (prewarm screen), `e4b6be4` (fence ref), `b36569f` (hang watchdog), `fdbbf72` (pager step), `e46aec6` (seg heaps), `35f08fc` (pressure gov), `f339359` (mip store fallback), `15e6fe8` (frame spin), `c22edf5`/`0a98420`/`587bddb` (XMA audio), `de8932b`/`28ec0a0` (shader strips), `b9a31b1`/`5bd0820`/`1d90289` (render scale, mip bias), `78a1cb5` (VODKA #222 test), `4a630e9` (cold texture evict), `f162799` (async geom), `f7280c7` (aspect-fit, nearest, fast ambient), `0d51f6f` (`WINMAC_MVFG_CLEAN`), `165806e` (watch recover), `0169ceb` (merge `d08a11c`), `6feb802` (switch macbox-gdk + auto-fullscreen).
- `git merge-base --all HEAD upstream/main` = `1f59afac944fa7d02a4f4fa5992121cd046f85ed` dan `6d9fb037b573b3d47f07f76006427afc0d5539fd`.
- `git merge-base --is-ancestor d08a11c upstream/main` → exit 1 (bukan ancestor). `git merge-base --is-ancestor d08a11c HEAD` → ya (lewat merge `0169ceb`).
- Lima commit WinMac hasil tulis ulang yang kontennya kembar dengan `polarized`: `067373c`↔`d629a6f`, `0d41c9e`↔`ec7554f`, `2ed0f57`↔`915eec3`, `fdf8611`↔`c130b80`, `a9459a9`↔`d08a11c`.

### 2.3 Patch ekuivalen (`git cherry`, `git patch-id --stable`)

- `git rev-list --count d08a11c..781f76d` = **98**.
- 4 commit identik `patch-id`: `0d41c9e` (`ec7554f`), `2ed0f57` (`915eec3`), `fdf8611` (`c130b80`), `a9459a9` (`d08a11c`).
- 2 commit kembaran merge/rebase: `067373c` (`d629a6f`), `6bbf906` (`d14462a`).
- Rekap kategori 98 commit: `sudah ada` 6, `fix` 12, `baru` 4, `eksperimental-tahan` 27, `bentrok` 49 (menyentuh berkas yang sudah diubah `polarized`, mis. `tools/macos/metal-bridge.sh`, `docs/tuning.md`, `crates/winmac-gpu/src/metal/queue.rs`, `tools/macos/launcher/*.swift`, `Cargo.toml`).

### 2.4 Tabel branch & tag `WinMac`

| branch/tag | hash | tanggal terakhir | jumlah commit sejak `d08a11c` | isi | stabilitas | relevansi | bug |
|---|---|---|---:|---|---|---|---|
| `main` (`origin/main`, `upstream/main`) | `781f76d` | 2026-12-15 | 98 | Branch tunggal; seluruh evolusi `v0.1.1`→`v0.1.6` (prewarm, archive batch, audio cushion/priority, FSR 4 opsional, editable PC controls + Xbox layout) | Campuran: inti Metal/audio stabil, FSR 4 bermasalah di macOS 27.2.1 (`sahib453/WinMac#118`) | Tinggi (sumber utama backport selektif) | `B3`, `B6`, `B10`, `B11`, `B25`, `B29` |
| [`v0.1.0`](https://github.com/sahib453/WinMac/releases/tag/v0.1.0) | `09a35ce` | 2026-12-13 | 0 (pra-`d08a11c`) | Rilis awal Apple Silicon (basis `ec7554f`) | Baseline lama | Rendah (sudah di `polarized`) | — |
| [`v0.1.1`](https://github.com/sahib453/WinMac/releases/tag/v0.1.1) | `e592ca0` | 2026-12-13 | ~5 (setara `a9459a9`/`d08a11c`) | App Translocation, launcher awal | Stabil | Sudah di `polarized` (`0169ceb`) | — |
| [`v0.1.2`](https://github.com/sahib453/WinMac/releases/tag/v0.1.2) | `5019d33` | 2026-12-14 | 44 (`881db5f`) | Prebuild pipeline archive batch, present depth, descriptor sync, fix target 4-bit/colour space | Regresi invalidasi cache saat bump versi (`sahib453/WinMac#52`) | Sedang (ambil `8f96138`, `9aca948`, bukan bump) | `B10`, `B11`, `B29` |
| [`v0.1.3`](https://github.com/sahib453/WinMac/releases/tag/v0.1.3) | `da03a42` | 2026-12-14 | 70 (`b30e186`) | Auto shader prewarm, encoder binding reuse, batch widening, retry spatial audio, depth reuse | Lebih stabil; kaca interior putih masih ada (`sahib453/WinMac#87`) | Tinggi | `B10`, `B11`, `B27` |
| [`v0.1.4`](https://github.com/sahib453/WinMac/releases/tag/v0.1.4) | `91a9541` | 2026-12-14 | 94 (`2f2721a`) | Audio priority/cushion, fix kunci cache versi (`ba9a910`), FSR 4 opsional | Audio membaik sebagian; FSR 4 abort di macOS 27.2.1 | Tinggi untuk `ba9a910`/`47ee61d`; **tahan** FSR 4 | `B11`, `B25`, `B29`, `B31` |
| [`v0.1.5`](https://github.com/sahib453/WinMac/releases/tag/v0.1.5) | `04b09b8` | 2026-12-14 | 96 (`ca71539`) | Auto-updater GitHub in-place di `WinMac.app` | Stabil untuk upstream; menarik dari `sahib453/WinMac` | Bentrok identitas fork | — |
| [`v0.1.6`](https://github.com/sahib453/WinMac/releases/tag/v0.1.6) | `8d8286f` | 2026-12-15 | 98 (`781f76d`) | Editable PC controls, button prompts, `WINMAC_KEYMAP=xbox`, test launcher | Stabil di UI/kontrol; issue terbuka `#117`, `#118`, `#105`, `#87`, `#39` | Tinggi untuk kontrol/F10 | `B1`, `B10`, `B11`, `B25`–`B28`, `B32` |

Tidak ada branch lain di remote `sahib453/WinMac`.

### 2.5 Tabel klasifikasi 98 commit `WinMac` (`d08a11c..781f76d`)

Kolom `ID bug` memakai penomoran register baru (lihat `docs/bug-register.md`). Penomoran Task 2 `B12+` dipetakan sebagai berikut: cache key `#52` → `B29`, FSR 4 `#118` → `B25`.

| urutan | hash | tanggal | judul | kategori | bukti ekuivalen/konflik di polarized | rekomendasi | ID bug |
|---:|---|---|---|---|---|---|---|
| 1 | `4953382` | 2026-12-12 | mac: one shader conversion at a time (WINMAC_MSC_SERIAL=0 lets them overlap) | `bentrok` | Overlap 2/2 file dgn polarized (0d51f6f, 4a630e9, 6996031) | Evaluasi diff & port selektif | B11 (stutter PSO/shader) |
| 2 | `1eb2b08` | 2026-12-12 | mac: early starts make their programs from the IR cache only (WINMAC_EARLY_CACHED=0 converts them too) | `bentrok` | Overlap 5/6 file dgn polarized (0d51f6f, 25d3a4d, 4a630e9) | Evaluasi diff & port selektif | - |
| 3 | `6f05ab6` | 2026-12-12 | mac: the launcher keeps the Metal bridge's cache in target/metal-cache | `bentrok` | Overlap 2/2 file dgn polarized (ec7554f) | Evaluasi diff & port selektif | - |
| 4 | `6a12914` | 2026-12-12 | mac: the Metal bridge's cache folder is named by its converter library too | `bentrok` | Overlap 2/2 file dgn polarized (0d51f6f, 4a630e9, 6996031) | Evaluasi diff & port selektif | - |
| 5 | `86002ec` | 2026-12-13 | mac: optionally prewarm a fixed-size MetalFX temporal scaler in the background | `bentrok` | Overlap 2/3 file dgn polarized (0d51f6f, 4a630e9, 6996031) | Evaluasi diff & port selektif | B11 (stutter/stall #29) |
| 6 | `067373c` | 2026-12-13 | mac: add native WinMac launcher with guided setup, lighting controls and support | `sudah ada` | Rebase dari polarized d629a6f (14 file launcher sama) | Skip (sudah di HEAD) | - |
| 7 | `6bbf906` | 2026-12-13 | Merge PR #22: fit 16:9 by default and offer stretch-to-fill in the Mac launcher and CLI | `sudah ada` | Merge PR #22; padanan polarized d14462a | Skip (sudah di HEAD) | - |
| 8 | `0d41c9e` | 2026-12-13 | mac: use native Metal in the launcher and default to Balanced rendering | `sudah ada` | Identik patch-id dgn polarized ec7554f | Skip (sudah di HEAD) | - |
| 9 | `2ed0f57` | 2026-12-13 | mac: version the launcher and publish verified Apple Silicon archives on release tags | `sudah ada` | Identik patch-id dgn polarized 915eec3 | Skip (sudah di HEAD) | - |
| 10 | `fdf8611` | 2026-12-13 | mac: put the input file first for lipo -verify_arch on Xcode 16 | `sudah ada` | Identik patch-id dgn polarized c130b80 | Skip (sudah di HEAD) | - |
| 11 | `a9459a9` | 2026-12-13 | mac: explain App Translocation in the launcher and release v0.1.1 | `sudah ada` | Identik patch-id dgn polarized d08a11c | Skip (sudah di HEAD) | - |
| 12 | `c4b4d2b` | 2026-12-13 | mac: count cached shader refusals separately from usable hits | `fix` | Tidak overlap file di polarized (bersih) | Kandidat cherry-pick prioritas | B11 (stutter PSO/shader) |
| 13 | `d483cce` | 2026-12-13 | mac: resolve additional packed compute and graphics states | `fix` | Tidak overlap file di polarized (bersih) | Kandidat cherry-pick prioritas | - |
| 14 | `a208685` | 2026-12-13 | mac: prebuild native Metal pipeline states and persist archive batches | `bentrok` | Overlap 4/5 file dgn polarized (0d51f6f, 4a630e9, 6996031) | Evaluasi diff & port selektif | B11 (stutter PSO/shader) |
| 15 | `6aaf467` | 2026-12-13 | mac: expose optional prewarm with a live AppKit progress window | `bentrok` | Overlap 5/8 file dgn polarized (165806e, 1c28b22, 587bddb) | Evaluasi diff & port selektif | B11 (stutter PSO/shader) |
| 16 | `25e2289` | 2026-12-13 | mac: keep prepared Metal archives read-only during gameplay | `bentrok` | Overlap 2/2 file dgn polarized (0d51f6f, 165806e, 1c28b22) | Evaluasi diff & port selektif | B11 (stutter PSO/shader) |
| 17 | `667c877` | 2026-12-13 | mac: preserve valid motion and suppress vehicle ghosts in generated frames by default | `bentrok` | Polarized 0d51f6f (WINMAC_MVFG_CLEAN) sudah implementasi anti-ghosting berbeda di metal-bridge.sh | Tahan & bandingkan sebelum merge | B3 (ghosting FG) |
| 18 | `e5d7e8b` | 2026-12-13 | Merge MetalFX frame generation fixes for vehicle motion | `bentrok` | Polarized 0d51f6f (WINMAC_MVFG_CLEAN) sudah implementasi anti-ghosting berbeda di metal-bridge.sh | Tahan & bandingkan sebelum merge | B3 (ghosting FG) |
| 19 | `3b8c36b` | 2026-12-13 | Merge upstream main and clarify MetalFX prewarm sizes for Balanced and Quality | `baru` | Tidak overlap file di polarized (bersih) | Kandidat cherry-pick / evaluasi | B11 (stutter PSO/shader) |
| 20 | `abc7fa3` | 2026-12-13 | metal: skip scratch for direct dispatches and measure gaps across the full queue | `bentrok` | Overlap 2/3 file dgn polarized (0d51f6f, 4a630e9, 6996031) | Evaluasi diff & port selektif | B11/B4 (pacing/CPU) |
| 21 | `dd7ce83` | 2026-12-13 | Merge M5 Metal submission CPU improvements and queue timing | `baru` | Tidak overlap file di polarized (bersih) | Kandidat cherry-pick / evaluasi | B11/B4 (pacing/CPU) |
| 22 | `a551881` | 2026-12-13 | metal: offer targeted compiler cleanup for classified lighting gathers | `bentrok` | Overlap 2/2 file dgn polarized (90571df, ec7554f) | Evaluasi diff & port selektif | - |
| 23 | `4d93595` | 2026-12-13 | mac: optionally defer a busy mip cache check on submission | `bentrok` | Overlap 2/2 file dgn polarized (35f08fc, 4a630e9, ec7554f) | Evaluasi diff & port selektif | B9/B11 (streaming/mip) |
| 24 | `52fb108` | 2026-12-13 | metal: enable classified lighting gather cleanup by default | `bentrok` | Overlap 2/2 file dgn polarized (90571df, ec7554f) | Evaluasi diff & port selektif | - |
| 25 | `fffd8a8` | 2026-12-13 | metal: overlap independent ray geometry dispatches within a compute encoder | `bentrok` | Overlap 2/3 file dgn polarized (0d51f6f, 4a630e9, 6996031) | Evaluasi diff & port selektif | - |
| 26 | `cb7cbd6` | 2026-12-13 | metal: streamline top-level instance builds and refit vertex data only | `bentrok` | Overlap 1/3 file dgn polarized (0d51f6f, 4a630e9, 6996031) | Evaluasi diff & port selektif | - |
| 27 | `a6b4795` | 2026-12-13 | metal: add opt-in cleanup for profiled reflection material shaders | `bentrok` | Overlap 2/2 file dgn polarized (90571df, ec7554f) | Evaluasi diff & port selektif | B11 (stutter PSO/shader) |
| 28 | `12f9fb9` | 2026-12-13 | metal: skip redundant zero fills when recording shader arguments | `bentrok` | Overlap 1/1 file dgn polarized (6feb802) | Evaluasi diff & port selektif | B11 (stutter PSO/shader) |
| 29 | `db5af7b` | 2026-12-13 | metal: avoid unnecessary motion samples during frame interpolation repair | `bentrok` | Overlap 1/2 file dgn polarized (0d51f6f, 4a630e9, 6996031) | Evaluasi diff & port selektif | B3 (ghosting FG) |
| 30 | `90448bc` | 2026-12-14 | mac: let the submission thread help prepare Metal texture uploads on request | `bentrok` | Overlap 2/3 file dgn polarized (4a630e9, 6feb802, ec7554f) | Evaluasi diff & port selektif | B11/B4 (pacing/CPU) |
| 31 | `8f96138` | 2026-12-13 | mac: fix 4-bit targets, colour space, resolves and rectangle draws on Metal | `fix` | Overlap 7/10 file dgn polarized (0d51f6f, 1d90289, 4a630e9) | Port selektif dgn resolusi konflik | B10 (visual/glass/RT) |
| 32 | `778106b` | 2026-12-13 | mac: scale the made frame with MetalFX spatial when the window scaling is metalfx | `bentrok` | Overlap 1/1 file dgn polarized (0d51f6f, 4a630e9, 6996031) | Evaluasi diff & port selektif | - |
| 33 | `f69a873` | 2026-12-13 | formats: compare texture bytes 256 at a step in changed_runs | `baru` | Tidak overlap file di polarized (bersih) | Kandidat cherry-pick / evaluasi | B9/B11 (streaming/mip) |
| 34 | `6fc2810` | 2026-12-13 | mac: hash texture pages in eight lanes on Metal | `bentrok` | Overlap 1/1 file dgn polarized (4a630e9, 6feb802) | Evaluasi diff & port selektif | B9/B11 (streaming/mip) |
| 35 | `9aca948` | 2026-12-13 | mac: read alpha as one from textures with no alpha channel on Metal | `fix` | Overlap 1/1 file dgn polarized (1d90289, 6feb802, f339359) | Port selektif dgn resolusi konflik | B10 (visual/glass/RT) |
| 36 | `6a788b6` | 2026-12-13 | mac: clear rectangles of targets with no shader write by drawing on Metal | `fix` | Overlap 4/5 file dgn polarized (0d51f6f, 1d90289, 4a630e9) | Port selektif dgn resolusi konflik | B10 (visual/glass/RT) |
| 37 | `363238d` | 2026-12-13 | metal: WINMAC_METAL_PRESENT_DEPTH, presents in flight (1 unless set, capped at 3) | `bentrok` | Overlap 1/1 file dgn polarized (b36569f, e4b6be4) | Evaluasi diff & port selektif | B11/B4 (pacing/CPU) |
| 38 | `2fdfa0e` | 2026-12-14 | mac: save Metal pipelines in batch files and read them all at the start | `bentrok` | Overlap 1/1 file dgn polarized (0d51f6f, 4a630e9, 6996031) | Evaluasi diff & port selektif | B11 (stutter PSO/shader) |
| 39 | `3837447` | 2026-12-14 | mac: keep Metal's converted shaders and pipelines in WinMac's cache folder | `bentrok` | Overlap 5/7 file dgn polarized (0d51f6f, 1d90289, 4a630e9) | Evaluasi diff & port selektif | B11 (stutter PSO/shader) |
| 40 | `625ba1a` | 2026-12-14 | mac: WINMAC_SKIP_MOVIES tells the title the movies it names are not there | `bentrok` | Overlap 1/2 file dgn polarized (ec7554f) | Evaluasi diff & port selektif | - |
| 41 | `99abec4` | 2026-12-14 | mac: optionally reuse recorded Metal command segments at submission | `bentrok` | Overlap 2/4 file dgn polarized (b36569f, e4b6be4, ec7554f) | Evaluasi diff & port selektif | - |
| 42 | `0c141b9` | 2026-12-14 | mac: optionally share Metal descriptor range sync with heap workers | `bentrok` | Overlap 2/4 file dgn polarized (1d90289, 6feb802, ec7554f) | Evaluasi diff & port selektif | - |
| 43 | `e678179` | 2026-12-14 | mac: default empty render scale settings to Balanced (58%) | `fix` | Overlap 3/3 file dgn polarized (d629a6f, ec7554f) | Port selektif dgn resolusi konflik | - |
| 44 | `881db5f` | 2026-12-14 | mac: bump WinMac launcher and workspace to v0.1.2 (build 2) | `bentrok` | Bump versi/updater mengarah ke repo sahib453/WinMac; konflik Cargo.toml/Info.plist/App.swift | Tolak/adaptasi (pertahankan identitas polarized) | - |
| 45 | `22310cd` | 2026-12-14 | Local CPU comparison #33 | `eksperimental-tahan` | Commit tes/merge sementara cabang review upstream | Tahan (noise riwayat tes lokal) | - |
| 46 | `a434d27` | 2026-12-14 | Local CPU comparison #36 | `eksperimental-tahan` | Commit tes/merge sementara cabang review upstream | Tahan (noise riwayat tes lokal) | - |
| 47 | `95fa919` | 2026-12-14 | Local CPU comparison #43 | `eksperimental-tahan` | Commit tes/merge sementara cabang review upstream | Tahan (noise riwayat tes lokal) | - |
| 48 | `06e0cc2` | 2026-12-14 | Local CPU comparison #44 | `eksperimental-tahan` | Commit tes/merge sementara cabang review upstream | Tahan (noise riwayat tes lokal) | - |
| 49 | `095d2c5` | 2026-12-14 | Local comparison of PR 40 on CPU batch | `eksperimental-tahan` | Commit tes/merge sementara cabang review upstream | Tahan (noise riwayat tes lokal) | B11/B4 (pacing/CPU) |
| 50 | `c946ad2` | 2026-12-14 | Local PR 37 comparison retaining the frame generation color guard | `eksperimental-tahan` | Commit tes/merge sementara cabang review upstream | Tahan (noise riwayat tes lokal) | - |
| 51 | `ad0ee78` | 2026-12-14 | Test #24 conversion controls with #37 persistent cache location and converter identity | `eksperimental-tahan` | Commit tes/merge sementara cabang review upstream | Tahan (noise riwayat tes lokal) | - |
| 52 | `e94e8a1` | 2026-12-14 | Merge commit 'refs/winmac-review/30' into test/m5-cache | `eksperimental-tahan` | Commit tes/merge sementara cabang review upstream | Tahan (noise riwayat tes lokal) | - |
| 53 | `73cc35d` | 2026-12-14 | Test #31 offline prewarming with the current batched archive writer and ABI 32 | `eksperimental-tahan` | Commit tes/merge sementara cabang review upstream | Tahan (noise riwayat tes lokal) | B11 (stutter PSO/shader) |
| 54 | `faad896` | 2026-12-14 | mac: optionally widen Metal batch merging when work is queued | `bentrok` | Overlap 2/2 file dgn polarized (b36569f, e4b6be4, ec7554f) | Evaluasi diff & port selektif | B11/B4 (pacing/CPU) |
| 55 | `0642fba` | 2026-12-14 | mac: optionally reuse unchanged Metal encoder bindings | `bentrok` | Overlap 2/2 file dgn polarized (0d51f6f, 4a630e9, 6996031) | Evaluasi diff & port selektif | - |
| 56 | `391571e` | 2026-12-14 | Prepare the shader cache automatically before play and defer Metal pipelines to gameplay | `bentrok` | Overlap 6/10 file dgn polarized (165806e, 1c28b22, 1d90289) | Evaluasi diff & port selektif | B11 (stutter PSO/shader) |
| 57 | `c7590ae` | 2026-12-14 | Retry full Wine spatial audio buffers on native Metal launches | `fix` | Overlap 3/5 file dgn polarized (587bddb, c22edf5, ec7554f) | Port selektif dgn resolusi konflik | B11 (audio #49/#50) |
| 58 | `11ac9c6` | 2026-12-14 | Merge commit 'refs/winmac-review/48' into test/m5-encoder | `eksperimental-tahan` | Commit tes/merge sementara cabang review upstream | Tahan (noise riwayat tes lokal) | - |
| 59 | `53452a7` | 2026-12-14 | Test PR #53 with #48 and retain both tuning switches | `eksperimental-tahan` | Commit tes/merge sementara cabang review upstream | Tahan (noise riwayat tes lokal) | - |
| 60 | `bdb3993` | 2026-12-14 | Enable backlog batching and encoder binding reuse in the native Metal launcher | `bentrok` | Overlap 2/2 file dgn polarized (ec7554f) | Evaluasi diff & port selektif | B11/B4 (pacing/CPU) |
| 61 | `d60d353` | 2026-12-14 | Show shader pack progress only during translation and label the in-game Metal pipeline queue | `bentrok` | Overlap 3/8 file dgn polarized (0d51f6f, 4a630e9, 6996031) | Evaluasi diff & port selektif | B11 (stutter PSO/shader) |
| 62 | `ca5c365` | 2026-12-14 | Save full Metal archive batches promptly and ignore stale timers | `bentrok` | Overlap 1/2 file dgn polarized (0d51f6f, 4a630e9, 6996031) | Evaluasi diff & port selektif | B11 (stutter PSO/shader) |
| 63 | `5576ae8` | 2026-12-14 | Add optional offline Metal preparation for previously used pipelines | `bentrok` | Overlap 2/4 file dgn polarized (6feb802, ec7554f) | Evaluasi diff & port selektif | B11 (stutter PSO/shader) |
| 64 | `7feebdc` | 2026-12-14 | Prepare recent Metal pipelines from Graphics without changing Play settings | `bentrok` | Overlap 5/5 file dgn polarized (915eec3, d629a6f, ec7554f) | Evaluasi diff & port selektif | B11 (stutter PSO/shader) |
| 65 | `a42ff56` | 2026-12-14 | mac: optionally reuse gathered depth for Metal ambient shading | `bentrok` | Overlap 2/2 file dgn polarized (0d51f6f, 4a630e9, 6996031) | Evaluasi diff & port selektif | - |
| 66 | `7253a35` | 2026-12-14 | Enable #54 depth reuse for native Metal estimated lighting | `bentrok` | Overlap 3/3 file dgn polarized (ec7554f) | Evaluasi diff & port selektif | - |
| 67 | `69070bf` | 2026-12-14 | walk: see through scalar copies, spills and joins when a skipped region is opened | `fix` | Overlap 2/7 file dgn polarized (de8932b) | Port selektif dgn resolusi konflik | - |
| 68 | `f856094` | 2026-12-14 | mac: opt in to softer highlights on one static glass pipeline | `eksperimental-tahan` | PR #47 ditutup tanpa merge; opt-in eksperimental glass; overlap 4/10 file | Tahan (ditutup di upstream) | B10 (visual/glass/RT) |
| 69 | `071f977` | 2026-12-14 | Defer glass pipeline conversion on early Metal cache misses | `eksperimental-tahan` | PR #47 ditutup tanpa merge; opt-in eksperimental glass; overlap 0/1 file | Tahan (ditutup di upstream) | B10 (visual/glass/RT) |
| 70 | `b30e186` | 2026-12-14 | mac: bump WinMac launcher and workspace to v0.1.3 (build 3) | `bentrok` | Bump versi/updater mengarah ke repo sahib453/WinMac; konflik Cargo.toml/Info.plist/App.swift | Tolak/adaptasi (pertahankan identitas polarized) | - |
| 71 | `33bdbb2` | 2026-12-14 | mac: add synthetic MatMul replay and precision comparisons | `eksperimental-tahan` | Replay/probe offline & shadow blur opt-in; overlap 0/14 file | Tahan (hanya alat riset/eksperimental) | - |
| 72 | `113d572` | 2026-12-14 | mac: add offline density shadow blur replay and pixel comparisons | `eksperimental-tahan` | Replay/probe offline & shadow blur opt-in; overlap 0/8 file | Tahan (hanya alat riset/eksperimental) | - |
| 73 | `1c00c90` | 2026-12-14 | mac: add offline shadow mask dispatch and coverage checks | `eksperimental-tahan` | Replay/probe offline & shadow blur opt-in; overlap 0/8 file | Tahan (hanya alat riset/eksperimental) | - |
| 74 | `bbec4a9` | 2026-12-14 | mac: add offline HairOnly SIMD exchange replay and precision checks | `eksperimental-tahan` | Replay/probe offline & shadow blur opt-in; overlap 0/9 file | Tahan (hanya alat riset/eksperimental) | - |
| 75 | `cc4615f` | 2026-12-14 | mac: add offline Metal replay for presentation and compute fixtures | `eksperimental-tahan` | Replay/probe offline & shadow blur opt-in; overlap 0/9 file | Tahan (hanya alat riset/eksperimental) | B11/B4 (pacing/CPU) |
| 76 | `69d93a0` | 2026-12-14 | mac: add offline HairOnly ballot reuse probes and replay comparisons | `eksperimental-tahan` | Replay/probe offline & shadow blur opt-in; overlap 0/11 file | Tahan (hanya alat riset/eksperimental) | - |
| 77 | `c2aebb2` | 2026-12-14 | mac: add opt-in single-frame Metal presentation capture for offline replay | `eksperimental-tahan` | Replay/probe offline & shadow blur opt-in; overlap 1/3 file | Tahan (hanya alat riset/eksperimental) | B11/B4 (pacing/CPU) |
| 78 | `6ac3fe4` | 2026-12-14 | mac: optionally use 16x48 threadgroups for cached ambient shading | `bentrok` | Overlap 2/2 file dgn polarized (0d51f6f, 4a630e9, 6996031) | Evaluasi diff & port selektif | B11/B4 (pacing/CPU) |
| 79 | `24e669c` | 2026-12-14 | Merge #67: opt-in single-frame Metal presentation capture for offline replay | `eksperimental-tahan` | Replay/probe offline & shadow blur opt-in; overlap 0/0 file | Tahan (hanya alat riset/eksperimental) | B11/B4 (pacing/CPU) |
| 80 | `3e7ddcb` | 2026-12-14 | Merge #55: optional 16x48 threadgroups for cached ambient shading | `baru` | Tidak overlap file di polarized (bersih) | Kandidat cherry-pick / evaluasi | B11/B4 (pacing/CPU) |
| 81 | `313d6f9` | 2026-12-14 | mac: add opt-in paired shadow blur with extent back-off and HairOnly exchange variant with deferred cache misses | `eksperimental-tahan` | Replay/probe offline & shadow blur opt-in; overlap 2/8 file | Tahan (hanya alat riset/eksperimental) | B6 (shadow blur) |
| 82 | `4c2f38d` | 2026-12-14 | mac: let the paired shadow blur take the game's 512x512 vertical source and name refused textures | `eksperimental-tahan` | Replay/probe offline & shadow blur opt-in; overlap 1/6 file | Tahan (hanya alat riset/eksperimental) | B6 (shadow blur) |
| 83 | `47ee61d` | 2026-12-14 | mac: make the last start's MetalFX temporal scaler in the background and say why frame generation makes no frame | `fix` | Overlap 1/1 file dgn polarized (0d51f6f, 4a630e9, 6996031) | Port selektif dgn resolusi konflik | B11 (stutter/stall #29) |
| 84 | `9bda825` | 2026-12-14 | wine: count CoreAudio render streams that run dry, with an opt-in cushion | `fix` | Overlap 1/2 file dgn polarized (ec7554f) | Port selektif dgn resolusi konflik | B11 (audio #49/#50) |
| 85 | `70e98a0` | 2026-12-14 | docs: put back the tuning sections the previous commit removed by mistake | `fix` | Overlap 1/1 file dgn polarized (ec7554f) | Port selektif dgn resolusi konflik | - |
| 86 | `6228e31` | 2026-12-14 | mac: audio threads and the process ahead of other programs by default on native Metal | `bentrok` | Overlap 2/2 file dgn polarized (ec7554f) | Evaluasi diff & port selektif | B11 (audio #49/#50) |
| 87 | `ba9a910` | 2026-12-14 | shader: a release that only raises the version number keeps the translation cache | `fix` | Tidak overlap file di polarized (bersih) | Kandidat cherry-pick prioritas | B29 (cache key #52) |
| 88 | `ec55787` | 2026-12-14 | docs: the audio priority, cushion and diagnostics switches, the audio patch and how to read a stuttering run | `bentrok` | Overlap 1/2 file dgn polarized (ec7554f) | Evaluasi diff & port selektif | B11 (audio #49/#50) |
| 89 | `42d13ca` | 2026-12-14 | mac: optional FSR 4 upscaling in MetalFX temporal's place, the launcher's default once installed | `eksperimental-tahan` | FSR 4 eksperimental; Issue #118 abort di macOS 27.2.1; overlap 8/12 file | Tahan hingga fix selector macOS 27.2.1 (#118) | B25 (FSR4 macOS 27.2.1 #118) |
| 90 | `2d891d0` | 2026-12-14 | mac: frame generation stays selectable with FSR 4 | `eksperimental-tahan` | FSR 4 eksperimental; Issue #118 abort di macOS 27.2.1; overlap 6/7 file | Tahan hingga fix selector macOS 27.2.1 (#118) | B25 (FSR4 macOS 27.2.1 #118) |
| 91 | `c638118` | 2026-12-15 | launcher: an optional, skippable FSR 4 step on the System page | `eksperimental-tahan` | FSR 4 eksperimental; Issue #118 abort di macOS 27.2.1; overlap 8/9 file | Tahan hingga fix selector macOS 27.2.1 (#118) | B25 (FSR4 macOS 27.2.1 #118) |
| 92 | `a70475a` | 2026-12-15 | launcher: the Upscaler menu names MetalFX temporal while FSR 4 is not installed | `eksperimental-tahan` | FSR 4 eksperimental; Issue #118 abort di macOS 27.2.1; overlap 3/3 file | Tahan hingga fix selector macOS 27.2.1 (#118) | B25 (FSR4 macOS 27.2.1 #118) |
| 93 | `23107ab` | 2026-12-15 | launcher: Website and Support in the sidebar, with Ko-fi and GitHub Sponsors under Support | `bentrok` | Overlap 1/1 file dgn polarized (915eec3, d629a6f, ec7554f) | Evaluasi diff & port selektif | - |
| 94 | `2f2721a` | 2026-12-15 | mac: bump WinMac launcher and workspace to v0.1.4 (build 4) | `bentrok` | Bump versi/updater mengarah ke repo sahib453/WinMac; konflik Cargo.toml/Info.plist/App.swift | Tolak/adaptasi (pertahankan identitas polarized) | - |
| 95 | `237576d` | 2026-12-15 | launcher: check GitHub for a newer release and update in place | `bentrok` | Bump versi/updater mengarah ke repo sahib453/WinMac; konflik Cargo.toml/Info.plist/App.swift | Tolak/adaptasi (pertahankan identitas polarized) | - |
| 96 | `ca71539` | 2026-12-15 | mac: bump WinMac launcher and workspace to v0.1.5 (build 5) | `bentrok` | Bump versi/updater mengarah ke repo sahib453/WinMac; konflik Cargo.toml/Info.plist/App.swift | Tolak/adaptasi (pertahankan identitas polarized) | - |
| 97 | `fb7d102` | 2026-12-15 | launcher: the test covers Macs with and without frame generation | `bentrok` | Overlap 2/2 file dgn polarized (d629a6f, ec7554f) | Evaluasi diff & port selektif | - |
| 98 | `781f76d` | 2026-12-15 | Release WinMac v0.1.6 with editable PC controls and an Xbox layout | `bentrok` | Overlap 16/48 file dgn polarized (0d51f6f, 165806e, 1c28b22) | Evaluasi diff & port selektif | B11 (input/F10/kontrol) |

Catatan: nomor `#29`, `#49`, `#50`, `#52`, `#118`, `#47`, `#22`, `#24`, `#31`, `#33`, `#36`, `#37`, `#40`, `#43`, `#44`, `#48`, `#53`, `#54`, `#55`, `#67` pada tabel di atas semuanya `sahib453/WinMac`.

### 2.6 Tabel lisensi semua repo & komponen vendored

| repo / vendored | komponen & path | lisensi | sumber bukti (path:baris / tautan primer) | kompatibilitas backport & catatan distribusi |
|---|---|---|---|---|
| `polarized` (root & 12 crate) | Workspace `apps/winmac`, `crates/winmac-*` (termasuk `winmac-metal-host`, `winmac-metal-proto`) | `GPL-3.0-or-later` | `P:Cargo.toml` (`license = "GPL-3.0-or-later"`), `P:LICENSE:1-3`, `P:NOTICE:1-18` | Kompatibel penuh sesama `GPL-3.0-or-later` |
| `WinMac` (root & 12 crate) | Workspace `apps/winmac`, `crates/winmac-*` | `GPL-3.0-or-later` | `W:Cargo.toml`, `W:LICENSE:1-3`, `W:NOTICE:1-18` | Kompatibel penuh untuk cherry-pick/backport |
| `vodka` (root & crate workspace) | `apps/larp`, `crates/larp-{core,deflate,formats,game,gpu,hle,loader,opus,pe,pipeline,shader,tracy}` | `GPL-3.0-or-later` | `V:Cargo.toml`, `V:LICENSE:1-3` | Kompatibel penuh; pertahankan atribusi GPL-3.0 |
| `polarized` & `WinMac` (vendored shaders) | 72 berkas `.hlsl`/include di `shaders/replace/` (asal `skuza-oss` rev `b419376`) | `GPL-3.0-or-later` | `P:shaders/replace/34fb51b8a0312e82.compute.hlsl:1-2`, `W:NOTICE:22-27` | Kompatibel; wajib pertahankan header SPDX dan atribusi `skuza-oss` |
| `polarized` & `WinMac` (tabel Mesa) | Tabel opcode GFX10 `crates/winmac-shader/src/gfx10/opcodes.rs` | `MIT` | `P:crates/winmac-shader/src/gfx10/opcodes.rs:1-10`, `W:NOTICE:28-29` | Permisif; pertahankan notice Valve/Mesa |
| `polarized` & `WinMac` (AMD addrlib) | Aturan tiling RDNA2 `crates/winmac-formats/src/texture.rs` | `MIT` | `P:crates/winmac-formats/src/texture.rs:1-10`, `W:NOTICE:30-31` | Permisif; pertahankan notice |
| `polarized` & `WinMac` (patch Wine) | `tools/macos/patches/wineserver-view-tree.patch` + 3 patch CrossOver Wine (`coreaudio-*`, `ntdll-*`) | `LGPL-2.1-or-later` | `W:NOTICE:32-35`, `P:tools/macos/build-crossover-wine.sh` | Kompatibel dengan `GPL-3.0-or-later` (tercantum di `NOTICE`) |
| `WinMac` (adapter FSR 4) | `tools/macos/fsr4/` (mengunduh `UzenUPoZiTiV4ik/fsr4-native-macos` / `pikandchute/fsr4-native-macos` saat install) | Skrip adapter `GPL-3.0-or-later`; upstream `fsr4-native-macos` `TIDAK TERVERIFIKASI` | `W:tools/macos/fsr4/README.md:1-15` | Tidak dibundel di git; bermasalah di macOS 27.2.1 (`sahib453/WinMac#118`) |
| `vodka` (vendored C++) | `crates/larp-gpu/d3d12ma/` (AMD `D3D12MemAlloc`) | `MIT` | `V:crates/larp-gpu/d3d12ma/LICENSE.txt:1-15`, `V:crates/larp-gpu/d3d12ma/NOTICES.txt:4-15` | Permisif; tidak relevan untuk Metal |
| `vodka` (vendored C) | `third-party/libdeflate-1.27/` (dipakai `crates/larp-deflate`) | `MIT` | `V:third-party/libdeflate-1.27/COPYING:1-15` | Permisif, kompatibel |
| `vodka` (vendored C) | `third-party/opus-1.5.2/` (dipakai `crates/larp-opus`) | `BSD-3-Clause` | `V:third-party/opus-1.5.2/COPYING:1-30` | Kompatibel; sertakan teks `COPYING` |
| `vodka` (vendored Rust) | `crates/larp-ultrawide/` (`VI-Ultrawide v0.1.9` oleh `outcome`, `2368fc4`) | `TIDAK TERVERIFIKASI` (field `license` kosong, tanpa `LICENSE` lokal) | `V:crates/larp-ultrawide/Cargo.toml:1-8`, `V:crates/larp-ultrawide/src/lib.rs:1-8` | Wajib verifikasi lisensi upstream sebelum redistribusi/backport |
| `vodka` (profiler) | `crates/larp-tracy/` (`tracy-client =0.19.0`, `tracy-client-sys =0.30.1`) | Wrapper `GPL-3.0-or-later` (`license.workspace = true`); dependensi `TIDAK TERVERIFIKASI` | `V:crates/larp-tracy/Cargo.toml:1-31` | Fitur opsional `--features tracy` |
| `vodka` (launcher Tauri) | `launcher/` (`launcher/package.json`, `launcher/src-tauri/Cargo.toml`) | `TIDAK TERVERIFIKASI` per-manifest (mengikuti root) | `V:launcher/package.json:1-15`, `V:launcher/src-tauri/Cargo.toml:1-15` | Windows/Linux saja; tidak dipakai di macOS |
| `vodka` (vendored shaders) | `shaders/replace/` (109 `.hlsl`, tanpa header SPDX per berkas) | `GPL-3.0-or-later` (mengikuti root) | `V:LICENSE:1-3` | Kompatibel untuk backport selektif |

---

## 3. Audit `skuza-oss/vodka` (`v0.7.3` vs `v0.7.2` & HEAD) dan Perbandingan Kode (Task 3 + Task 4)

### 3.1 Cakupan tracker (snapshot `2026-12-14T21:25Z`)

- `skuza-oss/vodka` (`pushed_at 2026-12-14T17:35:49Z`, default `main`): 38 rilis; `issues?state=all` 2.405 item (25 halaman: 1.471 issue murni [1.168 open, 303 closed] + 934 PR); `pulls?state=all` 934 PR (624 open, 310 closed).
- `larpcity/larp` diverifikasi langsung untuk 8 nomor carry-over: `larpcity/larp#1544`, `#2998`, `#3260`, `#3261`, `#4326`, `#4913`, `#6131`, `#6509`.
- `iceboerg00/larp-amd#720` diverifikasi langsung.
- Praktik merge `skuza-oss/vodka`: banyak PR diintegrasikan langsung ke `main` (lewat `60e4ffd`, `cac12de`, `8ae22b0`), sehingga di API berstatus `merged_at: null` walau kodenya sudah ada di `main` dan tercatat di `CHANGELOG.md`.

### 3.2 Delta `v0.7.2` vs `v0.7.3` & HEAD remote

- HEAD remote `main` = [`8ae22b0`](https://github.com/skuza-oss/vodka/commit/8ae22b02f19c15bf0da60a8f0d4fb076004e88f7) (`ahead_by 0`, `behind_by 0` terhadap `v0.7.3`), identik dengan `references/vodka` lokal. Tidak ada commit pasca-`v0.7.3` sampai `2026-12-14T21:25Z`.
- [`v0.7.2`](https://github.com/skuza-oss/vodka/releases/tag/v0.7.2) (`2026-12-14T14:33:05Z`): `d488567` → [`eeb86ae`](https://github.com/skuza-oss/vodka/commit/eeb86ae) (jaga sidecar promoted lintas rilis) → [`389813d`](https://github.com/skuza-oss/vodka/commit/389813d) (CI anti-malware saja, 1 berkas workflow).
- [`v0.7.3`](https://github.com/skuza-oss/vodka/releases/tag/v0.7.3) (`2026-12-14T17:36:21Z`) = satu commit rilis `8ae22b0`: 84 berkas, +9583/−3746.
- `git diff --stat v0.7.2 v0.7.3 -- shaders/ crates/larp-shader` = **kosong**. Semua kandidat shader (HLSL, sidecar, `pairs.rs`, `CB_SHADER_MASK`, f16native, `#1088`/`#1141`/`#1065`, `larpcity/larp#6131`) tidak berubah di `v0.7.3`.

Commit `vodka` yang dipakai sebagai acuan:

| hash | tag (contains) | isi |
|---|---|---|
| `ce75e9b` | sebelum `v0.1.0` | base upstream cnf src_3 (`67a25de`) |
| `b766927` | `v0.3.0` | f16native, audio, leak fixes |
| `682324b` | `v0.4.14` | Bandaid Tier 1: `libdeflate`, `libopus`, arena keep |
| `cde79c7` | `v0.5.3` | `CB_SHADER_MASK` compact MRT (port `larpcity/larp#3260`/`#3261`, issue `larpcity/larp#3259`) |
| `682ed12` | `v0.6.0` | GPU BC detiling (`LARP_GPU_DETILE`) |
| `c0014e1` | `v0.6.0` | volumetric froxel `6697dff15287e544` |
| `bc10254` | `v0.6.2` | `inflate_cache.rs` |
| `b419376` | `v0.6.3` | sumber 72 HLSL `polarized` |
| `ad61e45` | `v0.7.0` | `xgamesave/order.rs`, `xasync` `larpcity/larp#4913` |
| `0585b40` | `v0.7.1` | `skuza-oss/vodka#991`, `#1048`, `#1141`, `#1065`, `larpcity/larp#6131`/`#6509`, `draw/water.rs`, `mips/maintenance.rs` |
| `60e4ffd` | `v0.7.2` | promoted bindings + sidecar, `CardConstPool`, `skuza-oss/vodka#1088`, `#1377`/`#1541`/`#1905`, `#1675`, `#1580`/`#1678`, `#1644`, RT generation, VSH5 |
| `cac12de` | `v0.7.2` | `frame/mip_limits.rs` (`skuza-oss/vodka#1296`) |
| `eeb86ae` | `v0.7.2` (tag) | jaga sidecar promoted lintas rilis |
| `389813d` | sesudah `v0.7.2` | CI anti-malware saja |
| `8ae22b0` | `v0.7.3` (tag) | satu commit rilis |

Fitur baru `v0.7.3` (`8ae22b0`):

| fitur v0.7.3 | bukti `path:baris` (`8ae22b0`) | relevansi Metal |
|---|---|---|
| RTX 40 sun-tile fix: `2f03a2df10503cef` & `9991e29feaa26e3e` jalur unpromoted (`lean`) di NVIDIA | `V:crates/larp-gpu/src/pipeline/host.rs:916` `SUN_TILE_HASHES`; flag `lean` `:614` (`60e4ffd`), dipakai `:800` | Hanya berarti bila promoted bindings diport; pemicu NVIDIA |
| Fix cache & urutan tulis promoted binding | `V:crates/larp-gpu/src/draw.rs` (+528/−), `V:crates/larp-gpu/src/host.rs` (+250/−) | Wajib ikut bila sidecar/promoted diport |
| Integritas `shader-replace/` (dimensi resource, shift konflik, DXIL korup, sidecar mismatch) | `V:crates/larp-gpu/src/shader_replace.rs:82-100` | Relevan untuk `P:crates/winmac-gpu/src/shader_replace.rs` |
| Uji kompatibilitas cache v0.7.2 | `V:crates/larp-gpu/tests/v072_cache_compat.rs:1-5` (513 baris) | Pola uji "zero-rebuild" cache |
| DLSS 5 Neural Rendering (RTX 20–50) | `V:crates/larp-gpu/src/dlss/nr/runtime.rs`, `runtime/caller.rs`, `runtime/digest.rs`, `runtime/direct.rs` | Windows/NVIDIA saja → ditolak |
| GPU detile scratch pool `skuza-oss/vodka#1310` (16 MiB, burst cap, trim idle) + `VODKA_BATCH_DETILE` | `V:crates/larp-gpu/src/detile_gpu.rs:49` `SCRATCH_BYTES`, `:63-65`, `:192` `trim_idle`, `:382` | Hanya bila detile GPU diport |
| `fast-bcpack 0.2.0` `skuza-oss/vodka#470` | `V:Cargo.toml:30`, `V:crates/larp-formats/src/bcpack.rs:1-4`, `V:crates/larp-formats/src/bcpack/parity.rs:202`; `Cargo.lock:173-176` | CPU Rosetta; isi crate (SIMD x86?) `TIDAK TERVERIFIKASI` |
| DirectStorage burst worker (≤12 thread) + batch tulis store 16 MiB | `V:crates/larp-hle/src/modules/dstorage.rs:421-422`, `V:crates/larp-hle/src/modules/dstorage/store.rs:68` | Relevan (CPU M5 10 core) |
| Mip map `RwLock` + kept-bytes atomik, compaction slice berdeadline | `V:crates/larp-gpu/src/mips.rs:645-646`, `V:crates/larp-gpu/src/mips/maintenance.rs:328-370` | Relevan; `P:crates/winmac-gpu/src/mips.rs:402` masih `Mutex` |
| Pelepasan heap off-thread `larp-heap-release`, maks 256 MiB pending | `V:crates/larp-gpu/src/heaps.rs:389`, `:396`, `:447` | Konsep relevan; implementasi D3D12 |
| `PriorityMode::Demand` `skuza-oss/vodka#2091`, `WORKER_QUANTUM=1` | `V:crates/larp-gpu/src/list/thin.rs:491`, `:571-580` | `polarized` tidak punya `list/thin.rs` |
| Default worker subrender per core (6/7/8) | `V:apps/larp/src/subrender.rs:284`, `:771` | Relevan (`P:apps/winmac/src/subrender.rs` tanpa `default_workers`) |
| `VODKA_SCOPED_BARRIERS=1` | `V:crates/larp-gpu/src/barriers.rs:406` | D3D12; konsep saja |
| Urutan timestamp sweep descriptor | `V:crates/larp-gpu/src/descriptor/stage.rs` (+147/−) | Konsep |
| SMT audio `skuza-oss/vodka#416` | `V:crates/larp-hle/src/modules/audio.rs:147` | Relevan HLE |
| `LARP_TITLE_WATCHDOG=lock-retry` `skuza-oss/vodka#1889` | `V:apps/larp/src/hooks.rs:57`, `:77` | Diagnostik Wine |
| Launcher Tauri Linux terpadu `skuza-oss/vodka#1820` | `V:launcher/src-tauri/*`, hapus `V:linux/launcher.py` | Windows/Linux → ditolak |

Regresi dan issue terbuka pasca-`v0.7.3` di `skuza-oss/vodka`:

- RTX 40 dark tile 16×16 (`skuza-oss/vodka#1757`, `#2195`) ditutup dan `FIXED` di 4080 SUPER/4090, tetapi muncul laporan baru: `skuza-oss/vodka#2404` (black squares shadows, RTX 4060), `#2396` (flicker tekstur kembali, RTX 5090/4080), `#2383` (blocky reflections, temporal smearing).
- Performa/stutter/shader `v0.7.3`: `skuza-oss/vodka#1905` (retest RX 6600M: Level 4 aktif, spike frametime GPU masih ada, `v0.7.2` bersih), `#2379` (Prepare Shaders launcher menghapus/memperlambat shader), `#2380`, `#2381`, `#2405`, `#2421`, `#2420` (dugaan regresi CPU 4C/8T).
- HP & interior: `skuza-oss/vodka#2225` (`v0.7.2`, terbuka: black boxes + HP in-game freeze/black screen), `skuza-oss/vodka#2370` (`v0.7.3`, terbuka: pencahayaan interior salah). Kaitan langsung ke `B1`/`B2` di `polarized`: `TIDAK TERVERIFIKASI`.

### 3.3 Tabel verifikasi 21+ issue/PR (`larpcity/larp` vs `skuza-oss/vodka`)

| nomor | repo asal | fitur/topik | status di `v0.7.3` & HEAD | bukti primer | status backport | ID bug |
|---|---|---|---|---|---|---|
| `skuza-oss/vodka#1675` | `skuza-oss/vodka` (PR open, diadopsi `v0.7.2`) | Pager 64 MiB cap (≤16 GiB), compaction thrashing, hybrid-CPU cap | `FIXED` (pager `64 MiB` & `low_ram()` sudah di `v0.7.2`/`v0.7.3`; PR masih open untuk bundel hybrid-CPU) | [`#1675`](https://github.com/skuza-oss/vodka/pull/1675), `60e4ffd`, `V:crates/larp-gpu/src/pager.rs:515-518,603` | `AMAN` | `B7`, `B30` |
| `skuza-oss/vodka#1377` | `skuza-oss/vodka` (PR closed, digantikan `60e4ffd`) | `cardmem` streaming pressure naik saat lewat budget | `FIXED` (diperluas ke Level 4) | [`#1377`](https://github.com/skuza-oss/vodka/pull/1377), `V:crates/larp-gpu/src/cardmem.rs:137` | `AMAN` | `B7`, `B9` |
| `skuza-oss/vodka#1541` | `skuza-oss/vodka` (PR open, sebagian `v0.7.2`) | Pisahkan spare GPU heap dari ruang kosong live buffer | `TERBUKA` (policy trim ada; pemisahan metrik masih PR open) | [`#1541`](https://github.com/skuza-oss/vodka/pull/1541), `V:crates/larp-gpu/src/heaps.rs:702` | `AMAN` | `B7` |
| `skuza-oss/vodka#1905` | `skuza-oss/vodka` (issue open) | Regresi frametime GPU 8 GB VRAM (RX 6600M) & Level 4 | `TERBUKA` (retest `8ae22b0` masih spike) | [`#1905`](https://github.com/skuza-oss/vodka/issues/1905), `V:crates/larp-gpu/src/cardmem.rs:137` | `PERBAIKI` | `B7` |
| `skuza-oss/vodka#1296` | `skuza-oss/vodka` (PR open, diadopsi `cac12de`) | `LARP_ADAPTIVE_MIP_LIMITS=1` (opt-in) | `FIXED` (opt-in di `v0.7.2`) | [`#1296`](https://github.com/skuza-oss/vodka/pull/1296), `V:crates/larp-gpu/src/frame/mip_limits.rs:14-28` | `AMAN` | `B9`, `B7` |
| `skuza-oss/vodka#1580` | `skuza-oss/vodka` (PR closed, superseded) | Backoff penolakan relokasi tekstur | `FIXED` (kebijakan per tekstur) | [`#1580`](https://github.com/skuza-oss/vodka/pull/1580), `V:crates/larp-gpu/src/mips/maintenance.rs:414-426` | `AMAN` | `B7` |
| `skuza-oss/vodka#1678` | `skuza-oss/vodka` (PR open, diadopsi `v0.7.2`) | Compaction tidak menolak tekstur sama berulang (`COMPACT_MOST_REFUSED`) | `FIXED` | [`#1678`](https://github.com/skuza-oss/vodka/pull/1678), `V:crates/larp-gpu/src/mips/maintenance.rs:414-426` | `AMAN` | `B7` |
| `skuza-oss/vodka#1544` | `skuza-oss/vodka` (PR open) | Skip cleanup build descriptor saat list reset (`draw.rs`) | `TERBUKA` (belum merge) | [`skuza-oss/vodka#1544`](https://github.com/skuza-oss/vodka/pull/1544) | `TAHAN` (D3D12-only) | `B7` |
| `larpcity/larp#1544` | `larpcity/larp` (PR closed, superseded `larpcity/larp#6506`) | Reuse scratch buffer `dstorage` | `FIXED` di `vodka` `v0.7.1` | [`larpcity/larp#1544`](https://github.com/larpcity/larp/pull/1544), `V:crates/larp-hle/src/modules/dstorage/scratch.rs:1-9` | `AMAN` | `B7`, `B9` |
| `larpcity/larp#339` | `larpcity/larp` (dirujuk di kode `vodka`) | Accounting plain file read di budget staging | `FIXED` di `vodka` `v0.7.1` | `V:crates/larp-hle/src/modules/dstorage.rs:946-950` (doc menyebut `larpcity/larp #339`), uji `:2013-2039`; `V:CHANGELOG.md:109` | `AMAN` (opt-in, ukur dulu) | `B22` |
| `skuza-oss/vodka#1324` | `skuza-oss/vodka` (PR open, diadopsi `v0.7.1`) | Tolak ukuran save blob wrapped `u32` & partial reads | `FIXED` | [`#1324`](https://github.com/skuza-oss/vodka/pull/1324), `V:crates/larp-hle/src/modules/xgamesave.rs:1072-1078` | `AMAN` | `B23`, `B11` |
| `larpcity/larp#4913` | `larpcity/larp` (PR merged 2026-12-12) | `xasync`: ikat pekerjaan terjadwal ke call asal | `FIXED` (diadaptasi `v0.7.0`–`v0.7.3`) | [`larpcity/larp#4913`](https://github.com/larpcity/larp/pull/4913), `V:crates/larp-hle/src/modules/xasync.rs:69-73` | `AMAN` | `B11` |
| `larpcity/larp#4326` | `larpcity/larp` (PR closed, superseded `#6131`) | Wave-barrier dalam loop (lane-pair) | `FIXED` lewat `larpcity/larp#6131` | [`larpcity/larp#4326`](https://github.com/larpcity/larp/pull/4326); hanya di `V:CHANGELOG.md:158` | `AMAN` (pakai `#6131`+`#6509`) | `B11` |
| `larpcity/larp#6131` | `larpcity/larp` (PR merged 2026-12-13) | Wave-barrier dalam loop (gantikan `#4326`) | `FIXED` (diadaptasi `v0.7.1`–`v0.7.3`) | [`larpcity/larp#6131`](https://github.com/larpcity/larp/pull/6131), `V:crates/larp-shader/src/emit/mod.rs:1171`, `V:crates/larp-shader/src/emit/lower.rs:4988` | `AMAN` | `B11` |
| `larpcity/larp#6509` | `larpcity/larp` (PR merged 2026-12-13) | Teruskan refusal `ONLY_DATA` lane-pair ke retry descriptor | `TIDAK TERVERIFIKASI` di `vodka` `v0.7.3` (hanya disebut bersama di `V:CHANGELOG.md:158`) | [`larpcity/larp#6509`](https://github.com/larpcity/larp/pull/6509) | `PERBAIKI` (cek sinkronisasi `emit_forms`) | `B11` |
| `skuza-oss/vodka#1088` | `skuza-oss/vodka` (PR closed, absorbed `60e4ffd`) | Koalesensi `s_buffer_load_dwordx{2,4,8,16}` → chunk-by-4 | `FIXED` | [`#1088`](https://github.com/skuza-oss/vodka/pull/1088), `V:crates/larp-shader/src/emit/lower.rs:9938-9945` | `AMAN` | `B7` |
| `skuza-oss/vodka#1141` | `skuza-oss/vodka` (PR open) | Presisi divisi & `arcp (0x10)` pada `1.0/x` | `TERBUKA` (`strict_fp_insts` ada sejak `v0.7.1`; `fdiv arcp` belum merge) | [`#1141`](https://github.com/skuza-oss/vodka/pull/1141), `V:crates/larp-shader/src/emit/bitcode.rs:1072-1074` | `TAHAN` (uji MSC dulu) | `B10` |
| `skuza-oss/vodka#1065` | `skuza-oss/vodka` (PR open, sebagian `v0.7.1`) | Skip zero-check / `FAST_MUL_LEGACY` saat `v_cmp_class` hanya cek ±Inf | `TERBUKA` (penyempitan `has_class_check` masih PR) | [`#1065`](https://github.com/skuza-oss/vodka/pull/1065), `V:crates/larp-shader/src/emit/bitcode/opt.rs:10611`, `V:CHANGELOG.md:124` | `TAHAN` | `B7` |
| `larpcity/larp#2998` | `larpcity/larp` (PR merged 2026-12-10) | Fog tile worklists dibatasi grid tampak (cegah sky blocks) | `FIXED` (rule per-hash `V:crates/larp-shader/src/emit/by_hash/code.rs:1705`) | [`larpcity/larp#2998`](https://github.com/larpcity/larp/pull/2998), `V:CHANGELOG.md:163` | `AMAN` (butuh modul `by_hash`) | `B10` |
| `skuza-oss/vodka#991` | `skuza-oss/vodka` (PR closed, diadopsi `v0.7.1`) | Layout mip chain tekstur 3D multi-depth block (awan) | `FIXED` | [`#991`](https://github.com/skuza-oss/vodka/pull/991), `V:crates/larp-formats/src/texture.rs:501-504` | `AMAN` | `B21` |
| `skuza-oss/vodka#1048` | `skuza-oss/vodka` (PR closed, diadopsi `v0.7.1`) | Grouping readback submission (exposure flash) | `FIXED` | [`#1048`](https://github.com/skuza-oss/vodka/pull/1048), `V:crates/larp-gpu/src/copyback/buffers.rs:443`, `V:crates/larp-gpu/src/host/sendprep.rs:441-445` | `AMAN` | `B2` (hipotesis) |
| `larpcity/larp#3260` | `larpcity/larp` (PR merged 2026-12-10) | `PS_CB_SHADER_MASK` (`0x13c`) compact MRT export | `FIXED` (port via `cde79c7`) | [`larpcity/larp#3260`](https://github.com/larpcity/larp/pull/3260), `V:crates/larp-shader/src/native.rs:108`, `V:crates/larp-shader/src/emit/lower.rs:539-564` | `AMAN` | `B20`, `B1` (hipotesis) |
| `larpcity/larp#3261` | `larpcity/larp` (PR merged 2026-12-10) | Bounded scalar table SRV reads (wajah gelap/makeup) | `FIXED` (port bersama `#3260` via `cde79c7`) | [`larpcity/larp#3261`](https://github.com/larpcity/larp/pull/3261), `V:crates/larp-shader/src/emit/by_hash/bounded_scalar_reads.rs` | `AMAN` (butuh `by_hash`) | `B20` |
| `iceboerg00/larp-amd#720` | `iceboerg00/larp-amd` (PR closed) | Skip sampel tak tertulis di refleksi air (invalid-ray) | `FIXED` di `vodka` `v0.7.1` | [`iceboerg00/larp-amd#720`](https://github.com/iceboerg00/larp-amd/pull/720), `V:crates/larp-shader/src/emit/by_hash.rs:832-834` | `AMAN` (butuh `by_hash`) | `B10` |
| `skuza-oss/vodka#720` | `skuza-oss/vodka` (issue open) | Black squares di shadows | `TERBUKA` | [`skuza-oss/vodka#720`](https://github.com/skuza-oss/vodka/issues/720) | `PERBAIKI` (risiko upstream untuk port shadow) | `B6` (risiko) |
| `skuza-oss/vodka#1320` | `skuza-oss/vodka` (PR closed, diadopsi `v0.7.1`) | Preservasi memory access saat koalesensi barrier | `FIXED` (`fn access_covers`) | [`#1320`](https://github.com/skuza-oss/vodka/pull/1320), `V:crates/larp-gpu/src/barriers.rs:967-971`, uji `:2769-2844`; nomor hanya di `V:CHANGELOG.md:162` | `AMAN` | `B6`, `B8` |
| `skuza-oss/vodka#1644` | `skuza-oss/vodka` (PR open, bagian lock di `60e4ffd`) | Release heap di luar alloc lock + `LARP_KEEP_SRV_LAYOUT=1` | `FIXED` (off-lock) / `TERBUKA` (`KEEP_SRV_LAYOUT`) | [`#1644`](https://github.com/skuza-oss/vodka/pull/1644), `V:crates/larp-gpu/src/ownedslab.rs:117` | `AMAN` (off-lock) / `TAHAN` (`KEEP_SRV_LAYOUT` D3D12/RDNA) | `B7` |

### 3.4 Tabel status bug per fitur kandidat (Task 3 §4)

| fitur | sumber versi | commit/PR | status bug lama di tag | regresi / issue terbuka | rekomendasi | tautan primer | ID bug |
|---|---|---|---|---|---|---|---|
| `PS_CB_SHADER_MASK` (`0x13c`) + bounded scalar SRV | `v0.7.2` (sejak `v0.5.3` via `cde79c7`) | `cde79c7`, `larpcity/larp#3260`, `larpcity/larp#3261` | `FIXED` (export MRT, wajah gelap) | `skuza-oss/vodka#2370` (interior lighting), `skuza-oss/vodka#2225` (HP freeze/black screen `v0.7.2`) | `AMAN` | [`larpcity/larp#3260`](https://github.com/larpcity/larp/pull/3260) | `B20`, `B1` |
| 37 replacement shaders & sidecar | `v0.7.2`/`v0.7.3` | `60e4ffd`, `eeb86ae`, `8ae22b0` | `FIXED` (pack lengkap + guard validasi) | `skuza-oss/vodka#2379` (Prepare Shaders `v0.7.3`) | `PERBAIKI` (audit per shader di MSC macOS) | [`v0.7.3`](https://github.com/skuza-oss/vodka/releases/tag/v0.7.3) | `B6`, `B10` |
| Promoted direct bindings + `CardConstPool` | `v0.7.2`/`v0.7.3` | `60e4ffd`, `8ae22b0` (`lean = true`) | `FIXED` (tile 16×16 RTX 40 `skuza-oss/vodka#1757` ditutup) | `skuza-oss/vodka#2404`, `skuza-oss/vodka#2396` | `TAHAN` | [`#1757`](https://github.com/skuza-oss/vodka/issues/1757), [`#2396`](https://github.com/skuza-oss/vodka/issues/2396) | `B7` |
| `pairs.rs` 32-lane & wave-barrier loop | `v0.7.2` (sejak `v0.7.1`) | `larpcity/larp#6131`, `larpcity/larp#6509` | `FIXED` (partikel/asap, hang barrier) | `skuza-oss/vodka#2404`, `skuza-oss/vodka#720` | `AMAN` di upstream; di Metal **TAHAN** sampai uji MSC (lihat §3.7) | [`larpcity/larp#6131`](https://github.com/larpcity/larp/pull/6131) | `B11`, `B6` (hipotesis) |
| `f16native.rs`, `#1088`, div/zero-check | `v0.7.2` | `60e4ffd`, `skuza-oss/vodka#1088`, `#1141`, `#1065` | `FIXED` (`#1088`); `#1141`/`#1065` parsial | Tidak ada regresi terisolasi; `#1141`/`#1065` open | `TAHAN` (wajib lolos `msc_tests`) | [`#1088`](https://github.com/skuza-oss/vodka/pull/1088) | `B7`, `B10` |
| `barriers.rs` (`TRANSITION_RUNS`, `COALESCE`, `SCOPED_BARRIERS`) | `v0.7.2`/`v0.7.3` | `60e4ffd`, `skuza-oss/vodka#1320`, `8ae22b0` | `FIXED` | `skuza-oss/vodka#2383` | `PERBAIKI` | [`#1320`](https://github.com/skuza-oss/vodka/pull/1320) | `B6`, `B8` |
| `draw/water.rs` & `iceboerg00/larp-amd#720` | `v0.7.2` (sejak `v0.7.1`) | `iceboerg00/larp-amd#720`, `adae0edb` | `FIXED` (garis biru tepi air) | Shimmer refleksi malam masih diinvestigasi (`V:CHANGELOG.md:177`) | `AMAN` | [`larp-amd#720`](https://github.com/iceboerg00/larp-amd/pull/720) | `B10` |
| Tekstur 3D `#991` & readback `#1048` | `v0.7.2` (sejak `v0.7.1`) | `skuza-oss/vodka#991`, `#1048` | `FIXED` | Tidak ada regresi terbuka | `AMAN` | [`#991`](https://github.com/skuza-oss/vodka/pull/991), [`#1048`](https://github.com/skuza-oss/vodka/pull/1048) | `B21`, `B2` |
| `cardmem.rs` Level 4 & `pager.rs` 64 MiB | `v0.7.2` | `#1675`, `#1377`, `#1541`, `#1905` | `FIXED` | `skuza-oss/vodka#1905`, `#2405` | `AMAN` dengan guard budget Metal | [`#1675`](https://github.com/skuza-oss/vodka/pull/1675) | `B7`, `B9`, `B30` |
| `mip_limits.rs` & compaction guard | `v0.7.2` | `cac12de`, `#1296`, `#1678` | `FIXED` | `skuza-oss/vodka#2405` (tekstur low-res `v0.7.3` RTX 4050 6 GB) | `AMAN` (opt-in) | [`#1296`](https://github.com/skuza-oss/vodka/pull/1296) | `B9` |
| `detile_gpu.rs` 16 MiB scratch + `VODKA_BATCH_DETILE` | `v0.7.3` | `8ae22b0`, `skuza-oss/vodka#1310` | `FIXED` (livelock arena) | `skuza-oss/vodka#2421`, `#2381` | `PERBAIKI` (tulis ulang Metal compute) | [`#1310`](https://github.com/skuza-oss/vodka/issues/1310) | `B7`, `B9` |
| `fast-bcpack 0.2.0` & `larp-deflate`/`inflate_cache` | `v0.7.2`/`v0.7.3` | `skuza-oss/vodka#470`, `larpcity/larp#1544` | `FIXED` | Tidak ada regresi tercatat | `AMAN` (batasi RAM `inflate_cache`) | [`#470`](https://github.com/skuza-oss/vodka/pull/470) | `B7`, `B9` |
| `PriorityMode::Demand` & `WORKER_QUANTUM=1` | `v0.7.3` | `8ae22b0`, `skuza-oss/vodka#2091` | `FIXED` | `skuza-oss/vodka#2420`, `#2380` | `PERBAIKI` (A/B di Rosetta/M5) | [`#2091`](https://github.com/skuza-oss/vodka/issues/2091) | `B4`, `B5` |
| `xgamesave/order.rs`, `xasync`, `gameinput/mnk.rs` | `v0.7.2` (sejak `v0.7.0`/`v0.7.1`) | `skuza-oss/vodka#1324`, `larpcity/larp#4913` | `FIXED` | Tidak ada regresi kritis | `AMAN` | [`#1324`](https://github.com/skuza-oss/vodka/pull/1324) | `B11`, `B23` |
| `audio.rs` SMT XMA | `v0.7.3` | `8ae22b0`, `skuza-oss/vodka#416` | `FIXED` | `#416` masih open menunggu konfirmasi | `AMAN` | [`#416`](https://github.com/skuza-oss/vodka/issues/416) | `B11`, `B31` |
| DLSS 5 NR & Tauri Linux | `v0.7.3` | `8ae22b0`, `skuza-oss/vodka#479`, `#272`, `#1820` | `TIDAK TERVERIFIKASI` di macOS | `skuza-oss/vodka#2323`, `#2385` | `TAHAN` (tidak relevan M5) | [`#479`](https://github.com/skuza-oss/vodka/pull/479) | — |

### 3.5 Selisih HLSL replacement (`shaders/replace/`)

Jumlah: `V:` (`8ae22b0`) = **109** `.hlsl` + 6 `.hlsli` + 64 `.views` + 6 `.interface` + 16 sidecar + README = 202 berkas. `P:` (`6feb802`) = **72** `.hlsl` (8 di `shaders/replace/`, 64 di `shaders/replace/rt/`) + 2 `.hlsli` + 64 `.views` + 5 `.interface` + README = 144 berkas (`git ls-files`).

Hanya di `polarized`: **0** berkas.

Hanya di `vodka` (37 `.hlsl`), format `nama | commit add, tag | isi baris 1`:

| berkas | add | isi |
|---|---|---|
| `07fb4c723c4241ed.compute.hlsl` | `ce75e9b`, v0.1.0 | CS_CombineFacingCountWithNearPlaneContribution_neither (underwater) |
| `0aa7934094794dbf.compute.hlsl` | `0585b40`, v0.7.1 | CS_FormulaOperation (LarpCity #183, vodka-rdna #51) |
| `136986812880cead.compute.hlsl` | `ce75e9b`, v0.1.0 | CS_GatherDensityAreaForReadBack |
| `191ecaed66eea3b1.compute.hlsl` | `ce75e9b`, v0.1.0 | CS_ShadowRenderTiledCascades (tiled shadow) |
| `1aa247ed3653b616.compute.hlsl` | `6640001`, v0.2.2 | water_shading CS_TransmissionVolumetrics_GenerateTiles |
| `1d7b30217b395cd8.vertex.hlsl` | `7a943dd`, v0.1.0 | zero-GS tiled-lighting TOPO(19) |
| `1f1fbd86759b3da2.compute.hlsl` | `ce75e9b`, v0.1.0 | CS_ProjDecalReduceClassification_Scalarized |
| `23f70fe3863757dc.vertex.hlsl` | `7a943dd`, v0.1.0 | zero-GS tiled-lighting TOPO(19) |
| `2561af9577c47289.compute.hlsl` | `ce75e9b`, v0.1.0 | ptfx_CS_lightAtlas_Sprite (partikel) |
| `25ebc92075b62822.vertex.hlsl` | `7a943dd`, v0.1.0 | zero-GS tiled-lighting TOPO(19) |
| `2d0cace65bc05bb2.pixel.hlsl` | `5ffa8f6`, v0.1.0 | PS_HairStrandVBuffer |
| `43e24028d4a1faef.pixel.hlsl` | `491d131`, v0.1.0 | PS_DeferredTextured (G-buffer MRT utama) |
| `43fc2af1f70920f1.pixel.hlsl` | `491d131`, v0.1.0 | PS_DeferredTexturedStdNC (terrain) |
| `456f02b52910aabc.pixel.hlsl` | `ebe88c9`, v0.1.0 | PS_CompositeIndirectDrawBlend (DoF) |
| `5bd95fdec765c0d6.mesh.hlsl` | `5ffa8f6`, v0.1.0 | MS_VS_PedTransformPreSkinD (TEXCOORD13/19) |
| `64ea0f3428db6a24.pixel.hlsl` | `ebe88c9`, v0.1.0 | PS_PropFoliageDeferredTo_GBuffer_490a951c |
| `6539386abadf88c7.pixel.hlsl` | `ebe88c9`, v0.1.0 | PS_PropFoliageDeferredTo_GBuffer_33e09f97 |
| `6697dff15287e544.compute.hlsl` | `c0014e1`, v0.6.0 | volumetric froxel light-march |
| `6871d6e4b3ac9a10.compute.hlsl` | `ce75e9b`, v0.1.0 | CS_TransmissionVolumetrics |
| `72c739b61097456d.vertex.hlsl` | `7a943dd`, v0.1.0 | zero-GS tiled-lighting TOPO(19) |
| `7c1419b5888b6d38.compute.hlsl` | `ce75e9b`, v0.1.0 | CS_Gather_Classified_4 |
| `7c649c422f6208e4.pixel.hlsl` | `ce75e9b`, v0.1.0 | final full-screen post-process |
| `926c46bab3b86bd6.compute.hlsl` | `ce75e9b`, v0.1.0 | CS_TransmissionVolumetricsSubmerged |
| `a10179ab7eda0dc3.compute.hlsl` | `ce75e9b`, v0.1.0 | CS_TransmissionVolumetrics_VolumePortalsOnly |
| `a1bf269d5b19f025.compute.hlsl` | `ce75e9b`, v0.1.0 | CS_SortRayTiles |
| `b1eb5db361c10621.compute.hlsl` | `ce75e9b`, v0.1.0 | compute 64×1×1 (tanpa nama) |
| `b8f3f7979d6bbc50.compute.hlsl` | `ce75e9b`, v0.1.0 | CS_WriteRasterClassificationResults |
| `b96880482a17f632.compute.hlsl` | `ce75e9b`, v0.1.0 | CS_ProjDecalReduceClassification_Vectorized |
| `c07823591d4c66c0.compute.hlsl` | `ce75e9b`, v0.1.0 | compute 64×1×1 (tanpa nama) |
| `c3f65a5eb6b8cbb3.pixel.hlsl` | `ce75e9b`, v0.1.0 | pixel dengan VS `022926508d7aa8ba` |
| `c4183d3cbee28e8e.compute.hlsl` | `ce75e9b`, v0.1.0 | CS_ProjDecalResolve_Vectorized |
| `d3c330847c597f3c.compute.hlsl` | `ce75e9b`, v0.1.0 | CS_ClassifyTilesOptimised_v2 (tile 16×16) |
| `d72397c79be4bd1a.compute.hlsl` | `ce75e9b`, v0.1.0 | CS_CombineFacingCount…_BoundsCheck (nama asli terpotong di sumber) |
| `e4a9f58e3acfcf7b.compute.hlsl` | `ce75e9b`, v0.1.0 | CS_ProjDecalResolve_Scalarized |
| `e732a8b4bea4c0dd.vertex.hlsl` | `7a943dd`, v0.1.0 | VS_TileGridDefaultPass (DoF) |
| `ecbdc68c0c21db6f.compute.hlsl` | `ce75e9b`, v0.1.0 | CS_ClassifyTilesOptimised_v2 BoundsCheck |
| `f841ad74ec6e7367.mesh.hlsl` | `5ffa8f6`, v0.1.0 | MS_VS_PedTransformPreSkinD (TANGENT0/1) |

Komposisi: 22 compute + 8 pixel + 5 vertex + 2 mesh. Asal: 34 sejak `v0.1.0`, 1 `v0.2.2` (`6640001`), 1 `v0.6.0` (`c0014e1`, volumetric), 1 `v0.7.1` (`0585b40`). Fog tiles `larpcity/larp#2998` bukan HLSL, melainkan rule per-hash `V:crates/larp-shader/src/emit/by_hash/code.rs:1705`.

Berkas pendukung yang hanya ada di `vodka`: `ped_mesh_common.hlsli` (`5ffa8f6`), `prop_foliage_gbuffer.hlsli` (`ebe88c9`), `tiled_light_rect.hlsli` (`7a943dd`), `volumetric_froxel_march.hlsli` (`c0014e1`), `e4a9f58e3acfcf7b.compute.interface` (`0585b40`), dan 16 sidecar (§3.6).

Berbeda isi: **72 `.hlsl` (semuanya)**, `sha256[:12]` `vodka` → `polarized`. Semua bersufiks `.compute.hlsl`; daftar menulis stem 16-hex.

Di `P:shaders/replace/` (8): `0908c3a85098c08c` 96c365c381b0→97252fdcdabe; `2dc364df5d3278b8` 506e8eef4de1→0271a82c6774; `34fb51b8a0312e82` 6e58b78f6972→fbeaab65410b; `940c2635dc1312f4` 559ae4ec4e01→f223fbc41a2b; `a25ed0e3d4d521ba` 144336d6634e→685da0823e36; `b1317a69b11072be` 68c8c0faa829→e3414eb89167; `eae3498e6553afa8` 889b83ff7951→7d3b2a44c806; `f0c91b4d2578f5bf` 5ed554d028d2→38611adb35bc.

Di `P:shaders/replace/rt/` (64): `002e93a6cc2aa355` deeaa1911ed7→842320824a18; `02737aba304c298a` cf67cb77aa63→40239c48a098; `07c93bfb77fecebb` ea07ba897d92→58a49defba50; `0873f80dd84a3c5c` 4da832d67d7f→df5ed65f43f0; `08e50a381bf0a55d` cf5a9c50241e→6a049dc35120; `0e64f14fae060d04` 27699d7e98ff→b5c88ae0abb0; `0f9382de73901605` 0c2771a0eeac→19de85159da3; `0fa0a1fcb90a8d21` 28c9557b270a→c944df9c0c28; `1250dc0656b3c091` 8b02727ecd55→58b15493ed06; `17829ac71aab4e8d` 21496d5b16b6→eff9bc099dc0; `221925bf9ed4e06e` 4f2f1f3de6d1→de4879665ff8; `22f3f0f74693bff9` eda78ec07ae8→adfbfdb2ad47; `306e8053bb5c7b83` 5d36862f9c9d→6732b2179f15; `32ed072b9f845048` 7f78fc0d1cd1→c908aa674606; `3592426e3e9142d8` 2d5d4b6abd01→e5e2089793a4; `36f04a4ed0ad1d9b` f845179752af→da1e6b13adb3; `381ef16494cc782d` b8561cb9651c→4031d7083d18; `3adb6fc86da11a5b` ed936c1b3b47→f9e0a7059bec; `3d121c93c7f9a057` 9e7cdd6b4172→575eb4c69ffd; `41d9434155880e8a` 84672457f736→b31de1e6d8fc; `43ce3255529b200a` 5fae067a63e8→6c64dc62f63e; `47c46db387f30d7e` d4e0038c617c→e76d7378c194; `4e816e1ef600ddcf` 928676d62411→808fc1ee0133; `51ada146938b49a2` 5e275413fccf→dfa0eb8fd77f; `534b3645dd344ab2` 83e6dadddacf→ed0c6dc45b9a; `559d9f0184e15fe3` cb3ed70ac916→2d512afc8b6d; `5f13c9550dc4ab39` b04ab300482c→55f25ee4e564; `645f920002a6a43f` 0351d82807db→46674f4e2d57; `693d1d787d4a22eb` 36e4c347f7c6→42c044f43e4d; `6d7fe7745ab9c6d8` a1aafe69c4fe→4bd2910c70b0; `7ec122fc9eedf367` 6e688f57c889→95c1a13aa32e; `813783478ebb80e6` ae0797e8b6c9→35c552eb621a; `881646f629ed5b13` 12defe35f7ce→9890a4b98a51; `8e5d070d8d4793ea` e3d89ed6a839→72c61545ccbd; `96ccb14ef981fd85` 93701b1474cc→879db0cf29a9; `9701445db7a7e2f9` d10a3c694687→a072a4a1035d; `9ac4b1d124bf5473` 10f75dcbbe14→a430dbc156ad; `9ad3577822ed8af2` 1181514c1879→353e938f2825; `a1b20bc47e3c9597` 19ed97e5e2d1→6d11718c87ee; `a41f0b553a07e79d` e17ecbaf1848→e6ed27965730; `a74a0746279f960d` eb0e7c19ea41→381c57810ed8; `a96bb7e19625fc8d` 5d9cfa082ecc→68c2892c87f2; `aeb93e0888250bd3` 25d3c9d4a735→ec456b179da5; `afeea48bbb9913ad` cf944e67f4e2→a52fd184fc1e; `b0f711280e298008` 00ede9ee991d→b56a377b1ec8; `b1e1f8b58b12a8bb` ecc7508a08b3→942c1504e2a5; `b58eb3ca6ee46427` 9fee3b170212→9e63a47dc529; `be1e7049f0bd75d0` b3f2ddddc264→0a8bfca406fe; `be59cd593738e557` 6f629d22c57e→6adece71feeb; `c2d3fdeffa839418` a4f9ff03fe8b→687a47a0b089; `c44697c4f620d86e` 47dde58bd19f→83a0930954b9; `ca91c1392fd098a4` 305385820f2f→7d054019a5a1; `caf96a3229145fa6` 53def3163fb8→c4915d41ad75; `d50c03da6d935d87` ce73f82733ed→443c53411e53; `d5f6125b52723fc9` aac14d2cb25f→dedd6dd85da1; `dbdbf36298727135` a6f43736e143→3f258c51db34; `e8c962358d862e3f` 50888cfe22a1→d2cbf5e8fc04; `e9c39e7efe3c508d` ef77cdf104fe→84e64c2b3fb1; `f22a76fcb967ee59` 96bc291caf98→374237251331; `f607780aa8e502d0` 088c40728888→6a08b9e8db82; `f656e96a62bb116b` 43802e94b862→ddb3196f96c0; `f76abe011ea678b3` 82594b52e38d→557e8381cdd8; `fb515ca95d694c18` bba75368d553→d828aee570b6; `ffd9788ba9fec033` d2b79ffb9eec→56f834e2c11a.

Juga berbeda: `trace_shadow_rays.hlsli` (di `P:` pindah ke `rt/`), `view_heap_layout.hlsli`, `README.md`. Sama persis: 69 berkas (64 `.views` + 5 `.interface`).

Sebab perbedaan: `polarized` mengambil `vodka` `v0.6.3` (`b419376`) lalu mengganti batas heap dengan `NULL_SLOT`/`TITLE_LIMIT`/`HEAP_VIEW_SLOT` (`P:shaders/replace/README.md`, commit `1f59afa`). Uji normalisasi: `2dc364df5d3278b8` dan `0908c3a85098c08c` hanya beda 6 baris terhadap `b419376`. Empat shader promoted ditulis ulang `vodka` di `60e4ffd` (deklarasi `register(b128, space1)` di `V:shaders/replace/2dc364df5d3278b8.compute.hlsl:28`); versi `polarized` adalah versi pra-promoted. `HIPOTESIS`: memperbarui 4 HLSL itu tanpa sidecar dan tanpa dukungan promoted di translator akan gagal.

### 3.6 Sidecar bindings & `CardConstPool`

16 berkas, semua add `60e4ffd` (`v0.7.2`). Angka = baris data (tanpa komentar/baris kosong; tiap `.srvs` termasuk 1 baris `shift`):

| shader target | `.cbvs` | `.srvs` | `.tsrvs` | `.tuavs` |
|---|---|---|---|---|
| `2dc364df5d3278b8.compute` | 3 | 5 | 18 | 6 |
| `34fb51b8a0312e82.compute` | 4 | 4 | 20 | 11 |
| `940c2635dc1312f4.compute` | 3 | 5 | 24 | 6 |
| `f0c91b4d2578f5bf.compute` | 5 | 4 | 20 | 7 |

Format: `.cbvs` = `b_reg table_root_slot entry`; `.srvs` = `shift <ud_dword>` lalu `t_reg table_slot entry max_bytes`; `.tsrvs` = SRV tabel 1-DWORD Tier-3 `t_reg table_root_slot entry shape` (`raw`/`buf`); `.tuavs` = UAV tekstur `u_reg table_root_slot entry shape` (`tex2d`).

Mekanisme `vodka`:

- Kontrak di-embed saat compile: `V:crates/larp-gpu/src/shader_replace.rs:171-189` (`promotion_contract!` + `PROMOTIONS`, 4 entri), parse `:204-218`, cek cakupan `:236`, `:246`.
- Translator: `PROMOTED_CBV_BASE = 128` `V:crates/larp-shader/src/emit/shader.rs:30`, `USER_PROMOTED_SRV_SHIFTS = 0x10b` `:290`, isi `promoted_cbvs` `V:crates/larp-shader/src/emit/lower.rs:11764`, switch mati `with_promote_cbvs_disabled` `:398`.
- Host: `V:crates/larp-gpu/src/pipeline/host.rs:577`, `:1256-1258`; bind `V:crates/larp-gpu/src/draw.rs:5447-5449`; entri cache `V:crates/larp-gpu/src/shader_cache.rs:791-792`, `:918-920`.
- Pool: `CARD_CONST_FIRST` 256 KiB `V:crates/larp-gpu/src/host.rs:3463`, `CARD_CONST_FULL` 1 MiB, cap spare 32 MiB, `struct CardConstPool` `:3473`, `static CARD_CONST_SPARE` `:3520`. Tipe slab `ID3D12Resource`.
- Packaging: `V:apps/larp/build.rs:215`, uji `V:apps/larp/tests/shader_output.rs:58`, `:101`.

Celah `polarized`:

- Tidak ada parser sidecar; `P:crates/winmac-gpu/src/shader_replace.rs` (1.460 baris vs 2.166) hanya kenal `.views`/`.interface` (`:31`, `:39`, `:241-256`).
- Tidak ada `PROMOTED_*` di `P:crates/winmac-shader`; root CBV hanya `root_cbvs` (`P:crates/winmac-shader/src/emit/shader.rs:237`, `:429-446`).
- Root signature dibuat lewat MSC `IRRootSignatureCreateFromDescriptor` (`P:crates/winmac-metal-host/src/msc.rs:254-257`, versi 1.1 `:21`). Penerimaan MSC untuk root CBV `b128 space1` dan SRV tabel Tier-3 1-DWORD: `TIDAK TERVERIFIKASI`.
- Tidak ada pool konstanta setara `CardConstPool` di `P:crates/winmac-gpu/src/metal/memory.rs` (grep `CardConst` kosong).

### 3.7 `pairs.rs` 32-lane

- Lokasi `V:crates/larp-shader/src/emit/bitcode/pairs.rs` (1.195 baris, add `ce75e9b`, last `0585b40`). Header `:1-39`: satu thread host membawa lane konsol `n` dan `n+32`.
- API: `Module::pair_lanes` `pairs.rs:202`; `Shader::pair_lanes` `V:crates/larp-shader/src/emit/shader.rs:526-547` memaksa `wave_size = Some(32)` (`:545`) dan `threads = g/2`.
- Cakupan: **compute saja** (`shader.rs:529-536` menolak selain compute wave64 kelipatan 64 tanpa mesh). Tidak ada logika "shadow" (grep 0 hit).
- Pemicu: `need_pairs = loop_barriers || split_lds_atomics` `V:crates/larp-shader/src/emit/mod.rs:1138-1139`; rule per-hash `LanePairs` + `host_uses_wave32()` `mod.rs:1286-1291`; `LANE_PAIRS` `V:crates/larp-shader/src/emit/lower.rs:3306`, `:3338-3339`, dipakai `:4985-4986`; prasyarat wave32 `lower.rs:3378`; `WaveSize(32)` di DXIL `shader.rs:1491`.
- `polarized`: Metal dianggap host wave32 (`P:crates/winmac-gpu/src/shader_cache.rs:75-77`); strategi pengganti "halves" (`P:crates/winmac-gpu/src/shader_cache.rs:283-292`, `WINMAC_HALVES_ORDER`) dengan lowering lockstep `P:crates/winmac-shader/src/emit/lockstep.rs` (`one_console_wave` `:893`, dipanggil `:239`, `ec2ea91`). Tidak ada `pair_lanes` maupun `loop_barriers`. Kesetaraan `one_console_wave` dengan `loop_barriers`: `TIDAK TERVERIFIKASI`.
- Risiko MSC: hasil `pairs` memakai `WaveSize(32)`, ballot 64-bit dari 2×32, `waveReadLaneFirst` (`pairs.rs:460`), barrier group. Lockstep SIMD-group 32 di Apple GPU via MSC `TIDAK TERVERIFIKASI`. Efek yang didokumentasikan `vodka`: partikel berkedip/salah tekstur di GPU 32-lane (`V:CHANGELOG.md:157`) dan hang barrier di loop (`V:CHANGELOG.md:158`).

### 3.8 `PS_CB_SHADER_MASK` (`0x13c`) & compact MRT export

- `vodka` (`cde79c7`, `v0.5.3`, tidak berubah di `v0.7.3`): offset `V:crates/larp-shader/src/native.rs:39` (doc), `:108` const, field `:272-273`, parse `:667`. Routing `V:crates/larp-shader/src/emit/lower.rs:539-564` (`fn color_outputs` `:549`, dipanggil `:4057`, uji `:18784-18815`). Aturan: mapping compact hanya bila export menutup tepat `mrt0..mrtN-1` untuk N nibble aktif; selain itu mapping langsung (`:542-548`). Commit juga menyentuh `by_hash.rs`, `by_hash/bounded_scalar_reads.rs`, `emit/mod.rs`, `io.rs`.
- `polarized` (`6feb802`): konstanta tidak ada (`P:crates/winmac-shader/src/native.rs:103-108`: `PS_INPUT_ADDR 0x134`, `PS_DB_SHADER_CONTROL 0x138`, lalu `PS_PATCH_SIZE 0x148`). Export warna dipetakan `o.row == n` langsung (`P:crates/winmac-shader/src/emit/lower.rs:10921-10924`, `ec2ea91`).
- Dampak: perbaikan `vodka` didokumentasikan untuk wajah gelap di cermin (`larpcity/larp#3259`). Layar HP dalam ruangan memakai program dengan mask nibble jarang: `TIDAK TERVERIFIKASI` (perlu log hash shader saat bug muncul).

### 3.9 VSH5 shader cache

| aspek | `vodka` (`8ae22b0`) | `polarized` (`6feb802`) |
|---|---|---|
| magic | `VSH5` `V:crates/larp-gpu/src/shader_cache.rs:671` (`60e4ffd`) | `VSH2` `P:crates/winmac-gpu/src/shader_cache.rs:1072`; `VSL1` linked `:1074`; `VSHE` refused `:1076` |
| isi baru | promoted root/table bindings, `raw_uav_shift_base`, `packed_shifts` (`:668-670`) | — |
| integritas | BLAKE3 `entry_digest(key, body)` di ekor entri `:709-714`; cek `:849-852`; entri lama diterjemahkan ulang | Tidak ada digest per entri; validasi decode magic `:1228` |
| kunci | `cache_key` versi 2 = build + wave32 + diagnostics + rules + container `:587-604`; `postfx_key` `:548-562` | `key(SOURCE_HASH, ENCODING, limit, wave32)` `:82-89`; folder `blake3(build)[..16]` `:33` |
| lokasi disk | `cfg.cache_subdir("shaders")` `V:apps/larp/src/run.rs:48`; root `LARP_CACHE_DIR` atau `%LOCALAPPDATA%/larp/cache` `V:crates/larp-core/src/config.rs:28`, `:53-73` | `P:apps/winmac/src/run.rs:118`; `WINMAC_CACHE_DIR` atau `%LOCALAPPDATA%/winmac/cache` `P:crates/winmac-core/src/config.rs:96-98`, `:139-145` (di Wine = prefix) |
| invalidasi | ganti magic/encoding → miss; uji "zero-rebuild" `V:crates/larp-gpu/tests/v072_cache_compat.rs` | `ENCODING = include_bytes!("shader_cache.rs")` `:80` → setiap edit berkas ini mengganti folder cache |

Implikasi: port VSH5 sendirian tidak bernilai tanpa field promoted; bagian berguna adalah digest BLAKE3 per entri. Karena `ENCODING` di-hash, migrasi format di `polarized` otomatis memicu cache baru (cold rebuild, bukan korupsi).

### 3.10 Dekompresi (deflate/opus/`inflate_cache`) & audio

| aspek | `vodka` | `polarized` |
|---|---|---|
| deflate | `libdeflate 1.27` vendored `V:third-party/libdeflate-1.27/libdeflate.h:17`; crate `V:crates/larp-deflate` (`build.rs:2-12`, `cc = "1"`, `LARP_DEFLATE_SRC`); add `682324b` (`v0.4.14`) | `miniz_oxide = "0.9.1"` `P:Cargo.toml:42`; inflate `P:crates/winmac-hle/src/modules/dstorage.rs:1227-1229` |
| fallback | `zlib-rs 0.6.8` `V:Cargo.toml:45`; `LARP_INFLATE=zlib` `V:crates/larp-hle/src/modules/dstorage.rs:1500-1510` (default libdeflate) | — |
| opus | `libopus 1.5.2` `V:third-party/opus-1.5.2`; `V:crates/larp-opus/build.rs:47-56` (`LARP_OPUS_SRC`, SSE4.1/AVX2 bila `x86_64`); switch `LARP_OPUS` `V:crates/larp-hle/src/modules/apu.rs:150` | `opus-pure = "0.2.4"` `P:Cargo.toml:47`, `P:crates/winmac-hle/src/modules/apu.rs:19` |
| `inflate_cache` | `V:crates/larp-hle/src/modules/dstorage/inflate_cache.rs` 856 baris (add `bc10254`, `v0.6.2`): `SHARDS = 16` `:9`; budget RAM `:71-78` (≥48 GiB 768, ≥24 GiB 512, ≥15 GiB **192 MiB**, lainnya 0); override `LARP_INFLATE_CACHE_MB` `:87` | Tidak ada |
| scratch `larpcity/larp#1544` | `V:crates/larp-hle/src/modules/dstorage/scratch.rs:1-9` (`RETAIN_CAP = 8 MiB`); `#1984` reuse alokasi lane `V:crates/larp-hle/src/modules/dstorage.rs:885` | Tidak ada |
| plain-read accounting `larpcity/larp#339` | `fn staging_bytes` `V:crates/larp-hle/src/modules/dstorage.rs:950` (doc `:946-949`), dipakai `:780`, `:792`, `:826`; uji `:2013-2039`. `V:CHANGELOG.md:109` menggabungkan `#1544`/`#1984`/`#339` | `P:crates/winmac-hle/src/modules/dstorage.rs:842-848` hanya menghitung `ZLIB\|BCPACK\|PAGE_DESTINATION`; plain read = 0 staging; `STAGING` 32 MiB `:350`, cek `:614`. Dampak: `HIPOTESIS` |
| BCPack (v0.7.3) | `fast-bcpack =0.2.0` `V:Cargo.toml:30` | `P:crates/winmac-formats/src/bcpack.rs` (asal `ec2ea91`) |
| toolchain | `rust-toolchain.toml` 1.98.1, target `x86_64-pc-windows-msvc` | sama; build macOS `x86_64-pc-windows-gnullvm` via `P:.cargo/config.toml` (`CC_x86_64_pc_windows_gnullvm = tools/macos/gnullvm-cc.sh`, clang Homebrew + `llvm-ar`) |

Catatan build C: `polarized` sudah mengompilasi C (mimalloc) lewat `gnullvm-cc.sh` (`HIPOTESIS`: jalur `cc` crate bisa dipakai). Risiko di `V:crates/larp-opus/build.rs:56` (cek `target_env == "msvc"`); penerimaan flag `-msse4.1/-mavx2` oleh clang target `x86_64-w64-windows-gnu`: `TIDAK TERVERIFIKASI`. Nilai RAM yang dibaca Wine untuk `total_ram_gib()`: `TIDAK TERVERIFIKASI` (Mac 16 GB kemungkinan masuk tier ≥15 GiB → 192 MiB; set lewat env).

### 3.11 Memori & streaming (termasuk pager cap `low_ram`)

| kandidat | `vodka` `path:baris` (hash) | padanan `polarized` |
|---|---|---|
| keep arena (`skuza-oss/vodka#1675`) | `V:crates/larp-gpu/src/pager.rs:515-518` `keep_mb` 64/256 MiB; `:603` `limit = 0` bila `low_ram()`; `V:crates/larp-gpu/src/heaps.rs:261-271` `LOW_RAM`, ambang 2/3 GiB (`60e4ffd`) | `P:crates/winmac-gpu/src/pager.rs:504-515` idle reap 2 s (`WINMAC_PAGER_REAP_MS`), `:481-495` `WINMAC_PAGER_STEP_MB` (`fdbbf72`) |
| Pressure Level 4 (`#1377`/`#1905`) | `V:crates/larp-gpu/src/cardmem.rs:134-139`, `:334` `MOST_PRESSURE = 4`, `:456` `pressure_tick`, uji `:998` | `P:crates/winmac-gpu/src/metal/governor.rs:153-188` pressure 0–2 (`WINMAC_METAL_PRESSURE_GOV`), `:168` `pressure_level` |
| spare heap (`#1541`) | `V:crates/larp-gpu/src/heaps.rs:68` 5 s, `:70` 1 s over-budget, `:691-697`, `:702` | `P:crates/winmac-gpu/src/metal/governor.rs:25-27` (bridge mengembalikan heap kosong di atas `WINMAC_METAL_BUDGET_GB`) |
| heap release off-thread (v0.7.3) | `V:crates/larp-gpu/src/heaps.rs:389` 256 MiB, `:447` thread `larp-heap-release` | — |
| adaptive mip-limit (`#1296`) | `V:crates/larp-gpu/src/frame/mip_limits.rs:1-25` (`cac12de`), opt-in `V:apps/larp/src/hooks.rs:2796`, `:2838` | `P:crates/winmac-gpu/src/mips.rs:1638-1686` `kept_limit_for_pressure`, `WINMAC_KEPT_MIPS_MB` `:1694` |
| compaction guard (`#1580`/`#1678`) | `V:crates/larp-gpu/src/mips/maintenance.rs:296-305`; slice berdeadline `:328-370` (`8ae22b0`) | Tidak ada compaction |
| mip map lock | `V:crates/larp-gpu/src/mips.rs:645` `RwLock` | `P:crates/winmac-gpu/src/mips.rs:402` `Mutex` |
| GPU detile | `V:crates/larp-gpu/src/detile_gpu.rs` (`682ed12`; scratch `:49`, `:63-65`); `LARP_GPU_DETILE` `:273-279`; HLSL inline D3D12 `:12` | CPU `P:crates/winmac-gpu/src/heap_worker.rs:21`, `:607-609` |
| zoom / texevents | `V:crates/larp-gpu/src/texevents.rs` (6.217 baris) | Tidak ada |
| keep-old texture | `V:crates/larp-gpu/src/mips/allocation_tests.rs:296`, `:509-524`; `V:crates/larp-gpu/src/mips.rs:81`, `:207`; `V:CHANGELOG.md:102`, `:160` | Tidak ada jalur "incomplete growth" (`P:crates/winmac-gpu/src/mips.rs`, grep `incomplete` 0 hit) |
| frame reset room | — | `P:crates/winmac-gpu/src/metal/governor.rs:33-39` (1,4–1,8 GiB, `:36`), `RESET_ROOM` 1,5 GiB `:64` |

### 3.12 Renderer, barriers, water, 3D texture, readback, RT, opt shader

| kandidat | `vodka` | `polarized` |
|---|---|---|
| `barriers.rs` | 3.248 baris; `LARP_TRANSITION_RUNS` `:1662`, `LARP_COALESCE_LIST_BARRIERS` `:1702`; `VODKA_SCOPED_BARRIERS` `:406`; depth `:520`, `:556` | `P:crates/winmac-gpu/src/list/metal.rs:2320-2330` `WINMAC_METAL_NARROW_BARRIERS` |
| `draw/water.rs` | `:1-8` resolve `9a33a94e28209a2f`, split `V:crates/larp-gpu/src/indirect.rs:1378`; rule `V:crates/larp-shader/src/emit/by_hash/code.rs:47` | Tidak ada; `P:crates/winmac-gpu/src/texback.rs:7-13` jalur readback air lain |
| invalid-ray `iceboerg00/larp-amd#720` | `V:crates/larp-shader/src/emit/by_hash.rs:832-834`, `V:crates/larp-shader/src/emit/lower.rs:16803` | Tidak ada modul `by_hash` |
| scene colour R11G11B10 `adae0edb` | `V:crates/larp-gpu/src/poolheap.rs:496-498` | Tidak ada |
| tekstur 3D `#991` | `V:crates/larp-formats/src/texture.rs:501-504` | `P:crates/winmac-formats/src/texture.rs:536`, `:559` bentuk pra-fix |
| readback `#1048` | `V:crates/larp-gpu/src/host/sendprep.rs:441-445`, `V:crates/larp-gpu/src/copyback/buffers.rs:443` | Tidak ada |
| release di luar lock `#1644` | `V:crates/larp-gpu/src/ownedslab.rs:117` | Tidak ada |
| RT generation | `V:crates/larp-gpu/src/rt.rs:969` `struct Generation` | `P:crates/winmac-gpu/src/metal/rt.rs` (2.045 baris) tanpa `Generation` |
| f16native | `V:crates/larp-shader/src/emit/f16native.rs` | Tidak ada |
| `s_buffer_load` `#1088` | `V:crates/larp-shader/src/emit/lower.rs:9939-9946` | Tidak ada |
| divisi `#1141` | `V:crates/larp-shader/src/emit/bitcode.rs:1072-1074` | Tidak ada |
| zero-check `#1065` | `V:crates/larp-shader/src/emit/bitcode/opt.rs:10611` (`opt.rs` 19.308 baris vs `P:` 2.015) | Tidak ada |
| wave-barrier | `V:crates/larp-shader/src/emit/mod.rs:1171`, `V:crates/larp-shader/src/emit/lower.rs:4988` | `one_console_wave` `P:crates/winmac-shader/src/emit/lockstep.rs:893` (kasus berbeda); `lds_rounds` `P:crates/winmac-shader/src/emit/lower/lds_rounds.rs:15` |
| barrier access merge `#1320` | `V:crates/larp-gpu/src/barriers.rs:967-971`, uji `:2769-2844` | Tidak ada dedup global barrier |

Catatan struktural: `vodka` punya modul `emit/by_hash*` 5.156 baris (base `ce75e9b`) untuk aturan per program. `polarized` tidak punya. Banyak fix visual `vodka` (fog `larpcity/larp#2998`, water `iceboerg00/larp-amd#720`, sun tiles, `LanePairs`, bounded scalar `larpcity/larp#3261`) bergantung ke modul ini.

### 3.13 HLE, save & input

| kandidat | `vodka` | `polarized` |
|---|---|---|
| save FIFO | `V:crates/larp-hle/src/modules/xgamesave/order.rs:1-12` (485 baris, `ad61e45`); dipakai `V:crates/larp-hle/src/modules/xgamesave.rs:73-75`, `:493` | Tidak ada; submit sinkron `P:crates/winmac-hle/src/modules/xgamesave.rs:969-972` |
| validasi save `skuza-oss/vodka#1324` | `V:crates/larp-hle/src/modules/xgamesave.rs:1072-1078` `blob_size` | Tidak ada `blob_size` |
| `xasync` `larpcity/larp#4913` | `V:crates/larp-hle/src/modules/xasync.rs:69-73` `TaskCallback::AsyncWork(Arc<Call>)` | `P:crates/winmac-hle/src/modules/xasync.rs:690-700` `Work { call: Arc<Call> }`; pelepasan `Call` saat task ditolak `TIDAK TERVERIFIKASI` |
| input MnK | `V:crates/larp-hle/src/modules/gameinput/mnk.rs` 5.063 baris: `focus_lost` `:87`, `lose_focus` `:133`, F10 `:32`, `:50` | Tidak ada `mnk.rs`; keyboard→pad `P:crates/winmac-hle/src/modules/gameinput.rs` (F10 `:51`, `:71-76`, trigger Z/C `:165`); `P:crates/winmac-hle/src/modules/gameinput_mac.rs` |
| SMT audio `skuza-oss/vodka#416` | `V:crates/larp-hle/src/modules/audio.rs:147` | `P:crates/winmac-hle/src/modules/audio.rs` 2.151 baris, sejarah berbeda |

### 3.14 Tabel Prioritas Gabungan Backport (WinMac + `vodka` + status upstream + risiko Metal)

Sebelas domain baku: `shader`, `renderer`, `shadow`, `streaming`, `memori`, `LOD`, `density`, `pacing`, `HLE`, `input`, `Windows/Linux` (ditolak). Urutan tabel mengikuti prinsip §9: WinMac selektif dulu, lalu `vodka` per fitur. Effort untuk baris WinMac adalah estimasi sintesis dari jumlah overlap berkas di §2.5. Kolom `status bug upstream` memuat keputusan **TAHAN** bila bug upstream masih terbuka atau belum diperiksa. Switch `WINMAC_*` yang belum ada di repo adalah **nama usulan**, default aman = mati.

| sumber | commit/PR | domain | file | manfaat | status bug upstream | risiko ke Metal | effort S/M/L | perlu switch WINMAC_*? | ID bug |
|---|---|---|---|---|---|---|---|---|---|
| WinMac | `ba9a910` | shader | `crates/winmac-shader` (kunci cache tanpa nomor versi workspace) | Bump versi tidak membuang cache translasi | Memperbaiki `sahib453/WinMac#52` (issue masih open, pelapor konfirmasi membaik) | Rendah; berkas bersih tanpa overlap | S | Tidak | B29 |
| WinMac | `c4b4d2b` | shader | jalur cache shader (bersih) | Hitung penolakan cache terpisah dari hit | Tidak ada issue terbuka terkait | Rendah | S | Tidak | B11 |
| WinMac | `d483cce` | renderer | resolve packed compute/graphics state (bersih) | Lebih banyak state terurai | Tidak ada issue terbuka terkait | Rendah–sedang (state Metal baru) | S | Tidak | B10 |
| WinMac | `f69a873` | streaming | `crates/winmac-formats` `changed_runs` | Bandingkan 256 byte sekali jalan; fixture sintetik kepala: `changed_runs` BC7 −38,03 %, RGBA8 −30,28 % (`P:docs/astra-lab.md` di working tree kepala) | Tidak ada issue | Rendah (CPU murni) | S | Tidak | B9 |
| WinMac | `47ee61d` | pacing | `tools/macos/metal-bridge.sh` (overlap 1/1) | Scaler MetalFX temporal dibuat di background; alasan FG tanpa frame dilog | Menutup `sahib453/WinMac#29` (closed) | Sedang: konflik bridge; rebuild bridge wajib | M | Ya (`WINMAC_METALFX_PREWARM`, usulan) | B11 |
| WinMac | `8f96138` | renderer | 10 berkas Metal (overlap 7/10) | Fix target 4-bit, colour space, resolve, rectangle draw | Tidak ada issue terbuka khusus; kepala sudah punya kerja serupa di `astra/phase-1` (`0cd8cd3`, `0e496f4`) yang belum diverifikasi sintesis ini | Sedang–tinggi: konflik besar | L | Ya (usulan `WINMAC_METAL_RESOLVE_FIX`) | B10, B14 |
| WinMac | `9aca948` | renderer | 1 berkas (overlap 1/1) | Alpha dibaca 1 dari tekstur tanpa kanal alpha | Tidak ada issue terbuka | Rendah–sedang | S | Tidak | B10 |
| WinMac | `6a788b6` | renderer | 5 berkas (overlap 4/5) | Clear rectangle target tanpa shader write lewat draw | Tidak ada issue terbuka | Sedang | M | Tidak | B10 |
| WinMac | `69070bf` | shader | `walk` (overlap 2/7) | Walk melihat scalar copy/spill/join | Tidak ada issue terbuka | Sedang (cache shader dikunci ulang) | M | Tidak | B10 |
| WinMac | `c7590ae` | HLE | audio Wine (overlap 3/5) | Retry buffer spatial audio penuh | `sahib453/WinMac#49`/`#50` **open** → **TAHAN** sampai A/B audio | Nol (audio) | M | Ya (`WINMAC_AUDIO_STEADY`, sudah ada di W) | B31 |
| WinMac | `9bda825` | HLE | CoreAudio (overlap 1/2) | Hitung stream kering + cushion opt-in | `sahib453/WinMac#49`/`#50` **open** → **TAHAN** | Nol | S | Ya (cushion opt-in) | B31 |
| WinMac | `6228e31` | HLE | prioritas audio/proses (overlap 2/2) | Thread audio didahulukan | `#49`/`#50` **open**; `polarized` sengaja mematikan `AUDIO_PRIORITY`/`PROCESS_PRIORITY` (`P:tools/macos/play-main-mac.sh:247-248`) → **TAHAN** | Nol | S | Ya (`WINMAC_AUDIO_PRIORITY`, `WINMAC_PROCESS_PRIORITY`, sudah ada) | B31 |
| WinMac | `363238d` | pacing | `crates/winmac-gpu/src/metal/queue.rs` (overlap 1/1) | `WINMAC_METAL_PRESENT_DEPTH` (1 default, maks 3) | Tidak ada issue | Sedang: latency naik bila >1 | M | Ya (`WINMAC_METAL_PRESENT_DEPTH`, default 1) | B4, B5 |
| WinMac | `a208685`, `2fdfa0e`, `3837447`, `391571e`, `ca5c365`, `5576ae8`, `7feebdc`, `25e2289`, `6aaf467` | shader | pipeline archive, prewarm, cache folder (overlap 1/1 s.d. 6/10) | PSO prebuild + archive batch, prewarm sebelum main | Tidak ada issue terbuka khusus; `skuza-oss`-independen | Sedang: `MTLBinaryArchive` + ABI bridge | L | Ya (`WINMAC_PREWARM`, default `0`) | B11 |
| WinMac | `4953382`, `1eb2b08` | shader | konversi MSC serial, early cache-only | Kurangi lonjakan CPU konversi | Tidak ada issue | Rendah–sedang | M | Ya (`WINMAC_MSC_SERIAL`, `WINMAC_EARLY_CACHED`) | B11 |
| WinMac | `faad896`, `bdb3993` | pacing | batch merging saat backlog | Kurangi overhead submit | Tidak ada issue | Sedang | M | Ya (`WINMAC_PACKET_WINDOW`) | B7 |
| WinMac | `0642fba` | pacing | reuse binding encoder | CPU encode turun (`HIPOTESIS`) | Tidak ada issue | Sedang | M | Ya (`WINMAC_BIND_REUSE`) | B7 |
| WinMac | `a42ff56`, `7253a35`, `6ac3fe4`, `3e7ddcb` | renderer | ambient depth cache 160×90, threadgroup 16×48 | GPU ambient lebih murah (`KLAIM-KOMENTAR`) | `sahib453/WinMac#117` (estimate gelap tanpa langit) **open** → **TAHAN** sampai B1 dibisect | Sedang: kode bridge | M | Ya (`WINMAC_METAL_AMBIENT_DEPTH_CACHE`) | B1, B32 |
| WinMac | `667c877`, `e5d7e8b`, `db5af7b` (`METALFX_FG_PRESERVE`, `METALFX_FG_GUARD`, `W:tools/macos/play-main-mac.sh:226-227`) | pacing | MetalFX FG, `metal-bridge.sh` | Kurangi ghost kendaraan, jaga MV valid | Tidak ada issue; bentrok dengan `0d51f6f` (`WINMAC_MVFG_CLEAN`) → **TAHAN** sampai A/B B3 | Sedang: dua jalur anti-ghost berbeda | M | Ya (`WINMAC_METALFX_FG_PRESERVE`, `WINMAC_METALFX_FG_GUARD`) | B3 |
| WinMac | `abc7fa3`, `12f9fb9`, `90448bc`, `99abec4`, `0c141b9` | pacing | submit/scratch/upload/descriptor sync | CPU submit turun (`HIPOTESIS`) | Tidak ada issue | Sedang | M | Ya (opt-in masing-masing) | B7 |
| WinMac | `4d93595`, `6fc2810` | streaming | mip cache defer, hash page 8 lane | Hitch submit turun (`HIPOTESIS`) | Tidak ada issue | Rendah–sedang | M | Ya | B9 |
| WinMac | `781f76d` (kontrol PC, `controls.ini`, `WINMAC_KEYMAP=xbox`, `ONE_PAD`, F6) | input | launcher Swift + HLE input (overlap 16/48) | Kontrol bisa disunting, layout Xbox | Tidak ada issue terbuka khusus | Nol (input), konflik besar launcher | L | Ya (`WINMAC_KEYMAP`, `WINMAC_ONE_PAD`) | B11 |
| WinMac | `42d13ca`, `2d891d0`, `c638118`, `a70475a` | shader | FSR 4 adapter | Upscaler alternatif | `sahib453/WinMac#118` **open** (abort macOS 27.2.1) → **TAHAN** | Tinggi: abort di OS target | L | Ya (`WINMAC_FSR4`, default mati) | B25 |
| WinMac | `237576d`, `881db5f`, `b30e186`, `2f2721a`, `ca71539` (updater, bump) | Windows/Linux | `Update.swift`, `update.sh`, `Cargo.toml` | — | — | Menimpa fork dari `sahib453/WinMac` → **ditolak** | — | Tidak — **ditolak** | — |
| WinMac PR | `sahib453/WinMac#112` (`27d09fe`), `#114` (`2ff34aa`), `#119` (`bfb8981`), `#120` (`8f83954`), `#115` (`c8074bd`) | shader / pacing | mesh primitive count, strand opt, timing compute, governor backoff, HUD memori | Bervariasi | PR **open**, belum di-merge upstream → **TAHAN** | Bervariasi | M | Ya | B7, B33 |
| vodka-shared | `cde79c7` / `larpcity/larp#3260`, `#3261` (issue `larpcity/larp#3259`) | shader | `V:crates/larp-shader/src/native.rs:108`, `V:crates/larp-shader/src/emit/lower.rs:539-564` | Export MRT benar bila mask nibble jarang | `FIXED` sejak `v0.5.3`; `skuza-oss/vodka#2370`/`#2225` open tapi kaitan belum terbukti | Rendah: indeks signature DXIL; cek MSC | S | Ya (`WINMAC_CB_SHADER_MASK`, default mati sampai lolos `msc_tests`) | B20, B1 (hipotesis) |
| vodka-shared | `0585b40` / `skuza-oss/vodka#991` | streaming | `V:crates/larp-formats/src/texture.rs:501-504` → `P:crates/winmac-formats/src/texture.rs:536` | Layout tekstur 3D thick slab benar | `FIXED`, tanpa regresi terbuka | Rendah: CPU murni | S | Tidak | B21 |
| vodka-shared | `0585b40`+`60e4ffd` / `skuza-oss/vodka#1324` | HLE | `V:crates/larp-hle/src/modules/xgamesave.rs:1072-1078` | Tolak blob save >u32, baca terbatas | `FIXED`, tanpa regresi | Nol | S | Tidak | B23, B11 |
| vodka-shared | `ad61e45` / save FIFO | HLE | `V:crates/larp-hle/src/modules/xgamesave/order.rs` | Commit di background tanpa I/O di lock | Ada sejak `v0.7.0`, tanpa regresi | Nol; semantik save berubah | M | Ya (`WINMAC_SAVE_ORDER`) | B11 |
| vodka-shared | `ad61e45` / `larpcity/larp#4913` | HLE | `V:crates/larp-hle/src/modules/xasync.rs:69-73` | Lepas `Call` saat task ditolak | `FIXED` | Nol | S | Tidak | B11 |
| vodka-shared | `682324b` / Bandaid T1 (libdeflate) | streaming | `V:crates/larp-deflate`, `V:third-party/libdeflate-1.27`, `V:crates/larp-hle/src/modules/dstorage.rs:1500-1510` | Inflate lebih cepat di Rosetta (`HIPOTESIS`) | Default on, tanpa regresi tercatat | Rendah; risiko build C `gnullvm` | M | Ya (`WINMAC_INFLATE=libdeflate/miniz`) | B7, B9 |
| vodka-shared | `bc10254` + `0585b40` / `larpcity/larp#1544` (scratch) | memori | `V:crates/larp-hle/src/modules/dstorage/inflate_cache.rs:9`, `:71-93`; `V:crates/larp-hle/src/modules/dstorage/scratch.rs:9` | Cache inflate 16 shard; reuse buffer 8 MiB | Tanpa regresi; default 192 MiB di 16 GB | Rendah; RAM UMA dipakai bersama GPU | M | Ya (`WINMAC_INFLATE_CACHE_MB`, default 0, uji 64–128) | B9, B7 |
| vodka-shared | `0585b40` / `larpcity/larp#339` | streaming | `V:crates/larp-hle/src/modules/dstorage.rs:946-950` → `P:crates/winmac-hle/src/modules/dstorage.rs:842-848` | Plain read ikut budget staging | `FIXED` + uji | Rendah; bisa menurunkan throughput bila `STAGING` 32 MiB kecil | S | Ya (`WINMAC_DSTORAGE_PLAIN_STAGING`, default mati) | B22 |
| vodka-shared | `0585b40` / keep-old texture | streaming | `V:crates/larp-gpu/src/mips/allocation_tests.rs:296`, `:509-524`; `V:crates/larp-gpu/src/mips.rs:81`, `:207` | Tekstur lama tetap tampil saat growth/replace belum lengkap | `FIXED` + uji | Sedang: model mip `P:` beda | M | Ya (`WINMAC_KEEP_OLD_TEXTURE`) | B24 |
| vodka-v0.7.3 | `8ae22b0` / `skuza-oss/vodka#470` | streaming | `V:Cargo.toml:30`, `V:crates/larp-formats/src/bcpack.rs:1-4`, `bcpack/parity.rs` | BCPack ~2× (klaim rilis) | Baru `v0.7.3`; isi crate belum dicek → **TAHAN** sampai sumber crate diaudit | Rendah | S | Ya (`WINMAC_FAST_BCPACK`) | B7, B9 |
| vodka-v0.7.2 | `60e4ffd` / `skuza-oss/vodka#1675` | memori | `V:crates/larp-gpu/src/pager.rs:515-518`, `:603`; `V:crates/larp-gpu/src/heaps.rs:261-271` | Kurangi halaman arena tertahan saat RAM rendah | `FIXED` | Rendah; `P:` sudah idle-reap 2 s | S | Ya (`WINMAC_ARENA_KEEP_MB`) | B30, B11 |
| vodka-v0.7.2 | `60e4ffd` / `skuza-oss/vodka#1377`, `#1905`, `#1541` | memori | `V:crates/larp-gpu/src/cardmem.rs:134-139`, `:334`; `V:crates/larp-gpu/src/heaps.rs:68-70` | Thinning tekstur jauh sampai Level 4 + lepas spare heap | `#1905` **open** (spike frametime `v0.7.3`), `#1541` **open** → **TAHAN** Level 4; ambil konsep spare heap saja | Sedang: budget DXGI → `currentAllocatedSize`/pressure macOS | M | Ya (perluas `WINMAC_METAL_PRESSURE_GOV`) | B9, B30 |
| vodka-v0.7.2 | `cac12de` / `skuza-oss/vodka#1296` | LOD | `V:crates/larp-gpu/src/frame/mip_limits.rs:1-25`, `V:apps/larp/src/hooks.rs:2796` | Skala mip-limit saat tekanan | Opt-in; `skuza-oss/vodka#2405` **open** (tekstur low-res) → **TAHAN** sampai diperiksa | Rendah; butuh detour game | M | Ya (`WINMAC_ADAPTIVE_MIP_LIMITS`) | B9 |
| vodka-v0.7.2 | `60e4ffd` / `#1580`, `#1678` + `8ae22b0` slice | streaming | `V:crates/larp-gpu/src/mips/maintenance.rs:296-305`, `:328-370` | Compaction tidak menolak seluruh pass | `FIXED` | Sedang: `P:` tidak punya compaction | L | Ya | B9 |
| vodka-v0.7.3 | `8ae22b0` / mip `RwLock` | streaming | `V:crates/larp-gpu/src/mips.rs:645-646` | Kontensi lock mip turun | Baru; `#2421`/`#2381` (stutter umum) **open** → **TAHAN** | Rendah | S | Tidak | B7, B9 |
| vodka-v0.7.3 | `8ae22b0` / dstorage burst + store batch | streaming | `V:crates/larp-hle/src/modules/dstorage.rs:421-458`, `V:crates/larp-hle/src/modules/dstorage/store.rs:68` | Worker overflow ≤12 thread; batch tulis 16 MiB | Baru; `#2421`/`#2381` **open** → **TAHAN** | Rendah | M | Ya (`WINMAC_DSTORAGE_BURST`) | B7, B9 |
| vodka-v0.7.3 | `8ae22b0` / subrender default | density | `V:apps/larp/src/subrender.rs:284`, `:771` | Worker rekaman per core | Baru (klaim +4,4 % FPS RTX 3070 `TIDAK TERVERIFIKASI`) | Rendah; M5 10 core | S | Ya (`WINMAC_SUBRENDER_WORKERS`, sudah ada, default 8) | B7 |
| vodka-v0.7.3 | `8ae22b0` / `skuza-oss/vodka#416` | HLE | `V:crates/larp-hle/src/modules/audio.rs:147` | Mixer audio tidak stall | `#416` **open** menunggu konfirmasi → **TAHAN** | Nol; sejarah `audio.rs` beda | M | Tidak | B31 |
| vodka-shared | `0585b40` / `larpcity/larp#4326`, `#6131`, `#6509` | shader | `V:crates/larp-shader/src/emit/mod.rs:1138-1171`, `V:crates/larp-shader/src/emit/lower.rs:4985-4988` | Cegah hang barrier di loop | `#6509` `TIDAK TERVERIFIKASI` di `vodka` → **TAHAN** | Tinggi: butuh `pairs.rs` | L | Ya (`WINMAC_LANE_PAIRS`) | B11 |
| vodka-shared | `ce75e9b`→`0585b40` / `pairs.rs` | shader | `V:crates/larp-shader/src/emit/bitcode/pairs.rs`, `V:crates/larp-shader/src/emit/shader.rs:526-547` | Wave64 → wave32 lockstep | `skuza-oss/vodka#2404`, `#720` (shadow) **open** → **TAHAN** | Tinggi: `WaveSize(32)` + ballot di MSC belum diuji; bentrok "halves" | L | Ya (`WINMAC_LANE_PAIRS`) | B11, B6 (hipotesis) |
| vodka-shared | `b766927` / f16native | shader | `V:crates/larp-shader/src/emit/f16native.rs` | Narrowing f16 pendek | Tanpa regresi | Sedang: bit-exact wajib | M | Ya (`WINMAC_F16_NATIVE`) | B7 |
| vodka-v0.7.2 | `60e4ffd` / `skuza-oss/vodka#1088` | shader | `V:crates/larp-shader/src/emit/lower.rs:9938-9945` | Load raw buffer per 4/2 dword | `FIXED` | Sedang: semantik wrap 32-bit | M | Ya | B7 |
| vodka-shared | `0585b40` / `skuza-oss/vodka#1141` | shader | `V:crates/larp-shader/src/emit/bitcode.rs:1072-1074` | Jaga presisi divisi/inf | PR **open** → **TAHAN** | Sedang | M | Ya | B10 |
| vodka-shared | `0585b40` / `skuza-oss/vodka#1065` | shader | `V:crates/larp-shader/src/emit/bitcode/opt.rs:10611` | Buang guard nol mahal | PR **open** → **TAHAN** | Sedang (`opt.rs` 19k vs 2k baris) | M | Ya | B7 |
| vodka-shared | `ce75e9b`…`0585b40` / 37 HLSL | shader | `V:shaders/replace/*.hlsl` (§3.5) | Ganti terjemahan program bermasalah | `skuza-oss/vodka#2379` **open** → **TAHAN**, satu shader per commit | Tinggi: adaptasi `NULL_SLOT` + MSC; pixel/vertex/mesh belum ada pola di `P:` | L | Ya (per pack, pola `WINMAC_COMPUTE_PACK`) | B10, B6 (hipotesis `191ecaed66eea3b1`) |
| vodka-shared | `191ecaed66eea3b1` (CS_ShadowRenderTiledCascades) | shadow | `V:shaders/replace/191ecaed66eea3b1.compute.hlsl` | Tiled shadow cascade terjemahan ganti | `skuza-oss/vodka#720`, `#2404` **open** → **TAHAN** | Tinggi | M | Ya (pack terpisah) | B6 |
| vodka-shared | `ce75e9b` / `by_hash` | shader | `V:crates/larp-shader/src/emit/by_hash.rs` + `by_hash/*` (5.156 baris) | Infrastruktur rule per program | Tanpa regresi spesifik | Tinggi: modul tidak ada | L | Ya | B10 |
| vodka-shared | `0585b40` / VODKA #533, `iceboerg00/larp-amd#720` | renderer | `V:crates/larp-gpu/src/draw/water.rs`, `V:crates/larp-gpu/src/indirect.rs:1378` | Refleksi air full-res | Shimmer malam masih investigasi → **TAHAN** | Tinggi: perlu `by_hash` + dispatch split | L | Ya (`WINMAC_FULL_WATER`) | B10 |
| vodka-shared | `0585b40` / `skuza-oss/vodka#1048` | renderer | `V:crates/larp-gpu/src/host/sendprep.rs:441-445`, `V:crates/larp-gpu/src/copyback/buffers.rs:443` | Copy target exposure di belakang seluruh call | `FIXED` | Sedang: arsitektur copyback beda | M | Ya | B2 (hipotesis) |
| vodka-v0.7.2 | `60e4ffd` / transition runs, coalesce | renderer | `V:crates/larp-gpu/src/barriers.rs:1662`, `:1702`, `:520`, `:556` | Barrier digabung, depth/copy terpisah | `skuza-oss/vodka#2383` **open** → **TAHAN** | Sedang: model barrier Metal beda total; title memakai barrier group global | L | Ya (perluas `WINMAC_METAL_NARROW_BARRIERS`) | B2 (hipotesis), B7 |
| vodka-shared | `0585b40` / `skuza-oss/vodka#1320` | renderer | `V:crates/larp-gpu/src/barriers.rs:967-971`, uji `:2769-2844` | Gabung barrier tanpa buang akses `COMMON` | `FIXED` | Rendah sebagai aturan | S | Ya (ikut `WINMAC_METAL_NARROW_BARRIERS`) | B8 |
| vodka-shared | `682ed12` + `8ae22b0` / `skuza-oss/vodka#1310` | streaming | `V:crates/larp-gpu/src/detile_gpu.rs` (`:49`, `:192`, `:273-279`) | Detile BC di GPU | `#2421`/`#2381` **open** → **TAHAN** | Sedang: tulis ulang HLSL inline ke Metal compute | L | Ya (`WINMAC_GPU_DETILE`) | B7, B9 |
| vodka-v0.7.2 | `60e4ffd` / promoted + sidecar | shader | `V:shaders/replace/*.{cbvs,srvs,tsrvs,tuavs}`, `V:crates/larp-gpu/src/shader_replace.rs:171-218`, `V:crates/larp-shader/src/emit/shader.rs:30`, `:290` | Direct root binding 4 compute | `skuza-oss/vodka#2404`, `#2396` **open** → **TAHAN** | Tinggi: `IRRootSignature` + argument buffer | L | Ya (`WINMAC_PROMOTED_BINDINGS`) | B7 |
| vodka-v0.7.2 | `60e4ffd` / `CardConstPool` | memori | `V:crates/larp-gpu/src/host.rs:3463-3520` | Pool slab konstanta, spare 32 MiB | Ikut promoted → **TAHAN** | Sedang | M | Ya | B7 |
| vodka-v0.7.3 | `8ae22b0` / promoted cache + `lean` sun tile | shader | `V:crates/larp-gpu/src/pipeline/host.rs:916`, `V:crates/larp-gpu/src/draw.rs`, `V:crates/larp-gpu/src/host.rs` | Fix tile gelap 16×16 RTX 40 + race cache | `#1757` FIXED, `#2404` baru **open** → **TAHAN** | Pemicu NVIDIA | M | Ya (ikut `WINMAC_PROMOTED_BINDINGS`) | B7 |
| vodka-v0.7.2 | `60e4ffd` / VSH5 (digest saja) | shader | `V:crates/larp-gpu/src/shader_cache.rs:668-714`, `:849-852` | Digest BLAKE3 per entri | Tanpa regresi | Rendah | S | Tidak (format baru = folder baru) | B29 |
| vodka-v0.7.3 | `8ae22b0` / integritas shader-replace | shader | `V:crates/larp-gpu/src/shader_replace.rs:82-100` | Tolak dimensi/shift/DXIL/sidecar tak cocok | Baru, tanpa regresi | Rendah | S | Tidak | B10 |
| vodka-v0.7.2 | `60e4ffd` / `skuza-oss/vodka#1644` (off-lock) | memori | `V:crates/larp-gpu/src/ownedslab.rs:117` | Release heap di luar lock alloc | `FIXED` (off-lock); `KEEP_SRV_LAYOUT` **open** (tidak diambil) | Rendah (konsep) | S | Tidak | B11 |
| vodka-v0.7.3 | `8ae22b0` / heap release off-thread | memori | `V:crates/larp-gpu/src/heaps.rs:389-447` | Teardown heap tidak blok frame | Baru, tanpa issue khusus | Rendah; batas 256 MiB perlu dikecilkan di UMA | M | Ya | B11, B4 (hipotesis) |
| vodka-v0.7.2 | `60e4ffd` / RT generation | renderer | `V:crates/larp-gpu/src/rt.rs:969` | Lifetime BLAS/TLAS + UAV barrier | Tanpa regresi | Sedang; RT default mati di M5 | L | Ya | B6 |
| vodka-shared | `ce75e9b`→`60e4ffd` / `mnk.rs` | input | `V:crates/larp-hle/src/modules/gameinput/mnk.rs:32-143` | Fokus, F10, mouse asli | Tanpa regresi | Sedang: `P:` pakai keyboard→pad | L | Ya (`WINMAC_MNK`) | B11 |
| vodka-v0.7.3 | `8ae22b0` / `skuza-oss/vodka#2091` | pacing | `V:crates/larp-gpu/src/list/thin.rs:491`, `:571-580` | Prioritas translator demand-driven | `#2420`, `#2380` **open** → **TAHAN** | Tinggi: `P:` tanpa `list/thin.rs` | L | Ya | B4, B5 |
| vodka-v0.7.3 | `8ae22b0` / `skuza-oss/vodka#1889` | HLE | `V:apps/larp/src/hooks.rs:57`, `:77` | Diagnostik lock-retry di Wine | Opt-in, tanpa regresi | Rendah | S | Ya (`WINMAC_TITLE_WATCHDOG`) | B11 |
| vodka-shared | `682324b` / libopus | HLE | `V:crates/larp-opus`, `V:third-party/opus-1.5.2` | Decoder Opus referensi | Tanpa regresi | Rendah; build C | M | Ya (`WINMAC_OPUS=lib/pure`) | B31 |
| vodka-v0.7.3 | `8ae22b0` / `VODKA_SCOPED_BARRIERS` | Windows/Linux | `V:crates/larp-gpu/src/barriers.rs:406` | Scoped wait D3D12 | — | Tidak relevan | — | Tidak — **ditolak** | — |
| vodka-v0.7.3 | `8ae22b0` / DLSS 5 NR | Windows/Linux | `V:crates/larp-gpu/src/dlss/nr/runtime*.rs` | Neural rendering RTX | `skuza-oss/vodka#2323`, `#2385` | Tidak relevan | — | Tidak — **ditolak** | — |
| vodka-shared | `ce75e9b` / D3D12MA | Windows/Linux | `V:crates/larp-gpu/d3d12ma/` | Alokator D3D12 | — | Tidak relevan | — | Tidak — **ditolak** | — |
| vodka-shared | `ce75e9b` (DLSS/DLSS-FG/FSR/FSR-FG) + `b199bad` (XeSS, `v0.5.0`) | Windows/Linux | `V:crates/larp-gpu/src/dlss.rs:61`, `dlssfg.rs`, `fsr.rs:1-3`, `fsrfg.rs`, `xess.rs:1-3` | Upscaler PC | — | Tidak relevan (MetalFX ada) | — | Tidak — **ditolak** | — |
| vodka-v0.7.3 | `8ae22b0` / Tauri Linux `skuza-oss/vodka#1820` | Windows/Linux | `V:launcher/src-tauri/*` | Launcher Linux | — | Tidak relevan (launcher Swift) | — | Tidak — **ditolak** | — |

Domain `shadow` hanya punya kandidat `191ecaed66eea3b1` dan bergantung pada temuan B6 (§5.3). Domain `LOD` hanya `mip_limits.rs`. Domain `density` hanya subrender.

---

## 4. Hardware Gap, Referensi Series S & RTX 3050, Fidelity Gap Matrix & Default Switches (Task 5 + Task 7)

### 4.1 Tabel rasio hardware (denominator eksplisit)

Koreksi kepala diterapkan: **FP32 Apple M5 = `TIDAK TERVERIFIKASI`**. Apple tidak menerbitkan angka FP32 resmi untuk GPU M5. Angka ~4,1 TF dari Task 5 (CPU-Monkey/Notebookcheck) tidak dipakai, dan **tidak ada rasio FP32 M5 vs Series S atau vs RTX 3050** yang dihitung.

Perhitungan RTX 3050 6GB dari sumber primer: 2304 CUDA core × 1,47 GHz boost × 2 FLOP/clock = **6,77376 TFLOPS** teoretis ([NVIDIA GeForce RTX 3050](https://www.nvidia.com/en-us/geforce/graphics-cards/30-series/rtx-3050/)). Bandwidth: 14 Gbps × 96 bit / 8 = **168 GB/s** teoretis ([MSI RTX 3050 VENTUS 2X 6G OC](https://www.msi.com/Graphics-Card/GeForce-RTX-3050-VENTUS-2X-6G-OC/Specification)).

Satuan kapasitas memori: kapasitas DRAM vendor dibaca sebagai kelipatan biner (GiB) karena densitas chip DRAM biner. Bandwidth memakai GB/s desimal di semua kolom.

| metrik | Apple M5 base (10-core GPU, 16 GiB UMA) | Xbox Series S | RTX 3050 6GB (desktop) | rasio M5 / Series S (denominator Series S) | rasio M5 / RTX 3050 (denominator RTX 3050) | sumber |
|---|---|---|---|---|---|---|
| FP32 compute | **`TIDAK TERVERIFIKASI`** (tidak ada angka resmi Apple) | 4,0 TFLOPS (20 CU @ 1,565 GHz) | **6,77376 TFLOPS** (2304 × 1,47 GHz × 2) | **tidak dihitung** | **tidak dihitung** | [Xbox Series S](https://www.xbox.com/en-in/consoles/xbox-series-s), [NVIDIA RTX 3050](https://www.nvidia.com/en-us/geforce/graphics-cards/30-series/rtx-3050/) |
| Bandwidth memori puncak | 153 GB/s (dibagi CPU + GPU + display) | 224 GB/s (pool 8 GiB GPU-optimal); 56 GB/s (pool 2 GiB) | **168 GB/s** (14 Gbps × 96 bit / 8, VRAM khusus) | 153 / 224 = **0,6830×** | 153 / 168 = **0,9107×** | [Apple Newsroom M5](https://www.apple.com/newsroom/2025/10/apple-unleashes-m5-the-next-big-leap-in-ai-performance-for-apple-silicon/), [Xbox Series S](https://www.xbox.com/en-in/consoles/xbox-series-s), [MSI Ventus 2X 6G OC](https://www.msi.com/Graphics-Card/GeForce-RTX-3050-VENTUS-2X-6G-OC/Specification) |
| Memori GPU: budget launcher | 7,2 GiB (45 % × 16 GiB, `P:tools/macos/play-main-mac.sh:107-108`) | 8 GiB pool GPU-optimal (dari 10 GiB) | 6 GiB GDDR6 | 7,2 / 8 = **0,900×** | 7,2 / 6 = **1,200×** | kode `P:`, Xbox.com, NVIDIA |
| Memori GPU: saran driver | 11,84 GiB `recommendedMaxWorkingSetSize` (`L:device.log`, saran, bukan batas keras) | 8 GiB | 6 GiB | 11,84 / 8 = **1,480×** | 11,84 / 6 = **1,973×** | `L:device.log` |
| Fitur AI/matriks GPU | Neural Accelerator per GPU core, Metal 4 Tensor API | Tidak ada tensor core khusus | Tensor Core gen-3 | N/A | N/A | Apple Newsroom, NVIDIA |
| Daya GPU | `TIDAK TERVERIFIKASI` (angka ~8 W Task 5 non-resmi, tidak dipakai) | `TIDAK TERVERIFIKASI` | 70 W TGP (Task 5, TechPowerUp; tidak dicek ulang di halaman NVIDIA) | tidak dihitung | tidak dihitung | Task 5 |

Rasio pembanding non-M5 (referensi saja): FP32 Series S / RTX 3050 = 4,0 / 6,77376 = **0,5905×**; bandwidth Series S / RTX 3050 = 224 / 168 = **1,3333×**.

Catatan pembacaan: rasio memori membandingkan pool yang tidak setara. Memori M5 adalah UMA yang dibagi dengan macOS, Rosetta, Wine, dan guest CPU heap, sedangkan pool Series S dan VRAM RTX 3050 khusus GPU.

### 4.2 Judul game terverifikasi & profil render asli Series S

- Judul target: **Grand Theft Auto VI** build Xbox Series, executable yang didukung **`1.0.2.1`**. Bukti lokal: `V:README.md:49`, `:144` (build `1.0.2.1`), `V:README.md:271` (basis [`CNF-larp-GTA-6`](https://github.com/roystonfernz21/CNF-larp-GTA-6)), `V:README.md:270` (warisan `VI-Patch`); `P:README.md:58` ("runs an Xbox Series title on Apple Silicon Macs"), `P:README.md:45` (kernel MVFG dari `MetalVI`).
- Profil render Series S (sumber Digital Foundry: [console comparison](https://www.digitalfoundry.net/features/the-big-gta-6-console-comparison-ps5-vs-ps5-pro-xbox-series-x-and-series-s), [tech review](https://www.digitalfoundry.net/features/gta-6-ps5-vs-ps5-pro-xbox-series-x-and-series-s-which-console-plays-best), [video](https://www.youtube.com/watch?v=F3lxGD8HX2k)). Artikel penuh terhalang Cloudflare dan transkrip terkena rate limit, jadi parameter numerik yang tidak ada di ringkasan diberi `TIDAK TERVERIFIKASI`.
  - Resolusi: internal ~720p, output 1080p via AMD FSR 4 (4.1). Batas DRS min/max: `TIDAK TERVERIFIKASI`.
  - FPS: target 30; umumnya 30 atau "high-to-mid 20s", turun ke "low 20s" saat aksi berat, "mid-teens" di skenario ekstrem.
  - Tekstur/AF: filtering lebih lunak, streaming lebih ketat. Level AF dan mip bias: `TIDAK TERVERIFIKASI`.
  - Shadow: resolusi dan presisi lebih rendah, sebagian self-shadow cutscene hilang. Jumlah/ukuran cascade: `TIDAK TERVERIFIKASI`.
  - LOD/draw distance: detail geometri dan jarak streaming dikurangi. Skala numerik: `TIDAK TERVERIFIKASI`.
  - Crowd/traffic: simulasi inti utuh, kepadatan diturunkan dinamis. Persentase: `TIDAK TERVERIFIKASI`.
  - RT: **ON** (RTGI + RT reflections presisi rendah, hybrid SSR), lebih banyak artefak denoiser.
  - Volumetrics, awan, cuaca, partikel: dithered lookup + akumulasi temporal; detail awan dan rambut strand diturunkan. Parameter AO, fog, tone/gamma: `TIDAK TERVERIFIKASI`.

### 4.3 PortWatch VI (agregat) vs laporan komunitas RTX 3050 (per-GPU)

Snapshot primer kepala: `L:community.json` (`updated: 2026-12-14T21:37:32.038Z`; `note`: "Scores from PortWatch Lab reports"; `reference`: "an RTX 4070 / Ryzen 7 7700X-class PC at 1440p upscaled to 4K"). Snapshot ini menggantikan pembacaan Task 5 (`21:22:22.156Z`).

**Semua angka `builds.vodka` adalah agregat lintas GPU (NVIDIA + AMD, Windows + Linux) terhadap profil referensi RTX 4070-class. Angka ini bukan angka RTX 3050 dan bukan angka M5.**

| field `builds.vodka` (`rt: off`) | nilai | catatan |
|---|---|---|
| `gta.fps` | **34.2** | `fpsRange [33.4, 35]` |
| `lab.score` | **93.3** | Skor lab PortWatch. **`lab.score` (93,3) BUKAN persen playable.** |
| `worksShare` | **0.94** | Field terpisah dari `lab.score`. Definisi resmi field ini di situs `TIDAK TERVERIFIKASI`; namanya menunjuk porsi laporan yang berjalan |
| `lab.reached` / `gta.playable` | `playable` / `1` | Tahap tertinggi yang dicapai, bukan persentase |
| `gta.render` | 0.76 | `context.md` menulis 77 % |
| `gta.vramGb` / `gta.ramGb` | 7.6 / 11 | `context.md` menulis 7,7 + 11 |
| `testers` / `reports` / `withEvidence` | 832 / 428 / 36 | — |
| `crashesPerHour` | 0.13 | — |
| `byVendor` | NVIDIA 384 laporan @ 34.1; AMD 32 laporan @ 34.6 | agregat per vendor, bukan per model |
| `byOs` | Windows 408 @ 34.2; Linux 6 @ 30.6 | — |
| `features` | lighting 0.87, shadows 0.83, textures 0.74, characters 0.87, vegetation 0.84, water 0.88, sky 0.91, reflections 0.77, raytracing 0.51, vehicles 0.91, hud 0.94 | skor fitur, bukan persen |
| `modes.on` (RT on) | `lab.score 90`, `fps 26.8` (`[26.2, 27.5]`), `render 0.84`, `vramGb 11`, `ramGb 11`, `worksShare 0.97`, 432 laporan | — |
| `totals` (situs) | 5250 tester, 9651 laporan | — |

Laporan komunitas spesifik RTX 3050 (per-GPU, terpisah dari agregat; semua nomor `skuza-oss/vodka`):

| GPU | sumber | versi & setelan | hasil |
|---|---|---|---|
| RTX 3050 6GB | [`skuza-oss/vodka#968`](https://github.com/skuza-oss/vodka/issues/968) | v0.6.3, preset Series S, 1080p XeSS | ~18 FPS stabil sebelum FG, ~36 FPS dengan FG; crash sesudah ~5 menit |
| RTX 3050 6GB | [`skuza-oss/vodka#748`](https://github.com/skuza-oss/vodka/issues/748) | v0.6.1, Series S, 1080p DLSS Performance | Drop FPS berat saat mengendarai sport bike (tanpa angka) |
| RTX 3050 8GB | [`skuza-oss/vodka#234`](https://github.com/skuza-oss/vodka/issues/234) | v0.5.2, Series S | 15–19 FPS DLAA/native diam; 30–38 FPS dengan FG 2×; anomali DLSS turun ke 5–10 FPS |
| RTX 3050 Ti Laptop 4GB | [`skuza-oss/vodka#355`](https://github.com/skuza-oss/vodka/issues/355) | v0.5.4, Series S, 1080p DLSS Performance (960×544), FG off, 197 sampel | median 11,3 FPS; p90 14,7; p10 9,7; p5 9,1; median GPU 39 ms; 16 % jendela 5 s punya frame >100 ms; frame terpanjang 150 ms |
| RTX 3050 (laptop, 4 GB) | [`skuza-oss/vodka#1449`](https://github.com/skuza-oss/vodka/issues/1449), [`#477`](https://github.com/skuza-oss/vodka/issues/477) | all-low | 8–10 FPS; 2–6 FPS di kota tanpa FG |
| RTX 3050 | [r/GTA6PCRecomp `1yjgohp`](https://www.reddit.com/r/GTA6PCRecomp/comments/1yjgohp/anyone_got_a_good_vodka_setting_for_rtx_3050/) | native tanpa tweak vs preset rendah + DLSS 720p/900p | 6–7 FPS → 15–30 FPS |

`1% low` desktop RTX 3050 6GB: **`TIDAK TERVERIFIKASI`** (tidak ada log 1 % low; proksi terdekat p5/p10 9,1/9,7 FPS di RTX 3050 Ti 4GB `skuza-oss/vodka#355`).

### 4.4 Fidelity Gap Matrix 15 dimensi

Kolom `polarized sekarang` = nilai efektif saat user memilih "Default" di GUI (Task 7). Kolom `selisih` adalah perbandingan kualitatif karena nilai numerik Series S sebagian besar `TIDAK TERVERIFIKASI`. Kolom `bisa dikejar M5?` dan `biaya bandwidth` adalah `HIPOTESIS` sampai baseline gameplay terukur.

| dimensi | nilai Series S | polarized sekarang (preset user vs efektif) | selisih | bisa dikejar M5? (`HIPOTESIS`) | biaya bandwidth (`HIPOTESIS`) |
|---|---|---|---|---|---|
| resolusi | Internal ~720p → 1080p FSR 4.1; DRS min/max `TIDAK TERVERIFIKASI` | User "Balanced (58%)", output 1920×1080; efektif render **1120×624** + MetalFX temporal; batas Series S 1080p dan 2/3 (`P:apps/winmac/src/hooks.rs:355-360,397,412`; `P:crates/winmac-game/src/hooks.rs:183-189`; `P:crates/winmac-loader/src/resolution.rs:181`; `P:tools/macos/play-main-mac.sh:20,192`) | Internal `polarized` 1120×624 (698.880 px) sedikit di bawah 1280×720 (921.600 px) = 0,758× piksel; upscaler MetalFX vs FSR 4.1 | Ya (parsial): 59–66 % tersedia di GUI; biaya `BELUM TERUKUR` | Sangat tinggi: tiap piksel menambah beban G-buffer/post-FX di bus 153 GB/s bersama |
| mip | Streaming ketat sesuai pool 8 GiB; mip bias `TIDAK TERVERIFIKASI` | User "Texture levels to skip: Default"; efektif `METAL_TEX_MIP_DROP=0`, `KEPT_MIPS` dinamis 128–512 MiB (320 bila `WINMAC_SET=16gb`), `MIPS_ON_CARD=1` (`P:crates/winmac-gpu/src/metal/texture.rs:2632-2645`; `P:crates/winmac-gpu/src/mips.rs:1638-1656`; `P:tools/macos/play-main-mac.sh:113,224,227`) | Tidak ada mip yang dibuang; selisih kualitas `TIDAK TERVERIFIKASI` | Ya, dengan batas 16 GiB dan guard tekanan memori | Tinggi (kapasitas & paging) |
| AF | Filtering lebih lunak; level `TIDAK TERVERIFIKASI` | Tidak ada switch; anisotropy diteruskan dari title (clamp 1..16, `P:crates/winmac-gpu/src/descriptor/metal.rs:4049-4090`) | Sama dengan nilai title; `TIDAK TERVERIFIKASI` | Ya: paksa AF16 bisa ditambah sebagai switch (teknik M5 #7) | Sedang |
| shadow cascade | Resolusi/presisi rendah; sebagian self-shadow cutscene absen | Tidak ada kontrol resolusi/cascade; **shadow ray lampu lokal dilewati** (`WINMAC_RAY_SKIP=activate,shadow`, `P:crates/winmac-gpu/src/ray_skip.rs:108-121`; `P:tools/macos/play-main-mac.sh:68`); depth bounds diabaikan; bias D24 bergeser | `polarized` kehilangan shadow lampu lokal yang tetap ada di Series S (RT on) | Parsial: kembalikan shadow ray butuh BVH (`RAYS=1/compute`) atau jalur pengganti | Sedang–tinggi |
| draw distance/LOD | Geometri & jarak streaming diperketat; angka `TIDAK TERVERIFIKASI` | User "Default"; efektif **`DRAW_SCALE=0.7`** (README contoh 0.5); cull meshlet diperbaiki `DRAIN_BEFORE`/`CONSERVATIVE_HIZ` (`P:crates/winmac-hle/src/population.rs:12-21,190-192`; `P:tools/macos/play-main-mac.sh:92,141-142`) | 0,7× jarak detail title; skala title Series S sendiri tidak diketahui | Parsial: naik bertahap 0,8–1,0 dengan A/B | Tinggi (vertex, PSO, working set) |
| SSR | Hybrid dengan RT reflections, resolusi rendah | Tidak ada switch SSR; refleksi dari stand-in `AMBIENT_REFLECT`, `AMBIENT_REFLECT_FLOOR=0.15` (`P:tools/macos/play-main-mac.sh:66`; `P:crates/winmac-gpu/src/ambient_estimate_set.rs:130-152`) | Tanpa RT reflections; SSR terpisah title `TIDAK TERVERIFIKASI` | Parsial (tanpa RT reflections) | Sedang |
| AO | Dari RTGI/ambient presisi rendah | Tidak ada switch AO; cahaya tidak langsung `AMBIENT=estimate`, **`AMBIENT_FLOOR=0.1`** (kode 0,3) (`P:tools/macos/play-main-mac.sh:47,65`; `P:crates/winmac-gpu/src/ambient_estimate_set.rs:25-60,106-128`) | Stand-in perkiraan vs RTGI; lantai ambient sepertiga default kode | Ya (lantai 0,3 netral biaya, `HIPOTESIS`) | Rendah–sedang |
| volumetrics | Dithered + temporal; detail awan turun | Volume cahaya alpha **dikosongkan** (`ALPHA_LIGHT=0`, `P:crates/winmac-gpu/src/alpha_light.rs:1-28`; `P:crates/winmac-gpu/src/alpha_light_set.rs:31-42`); `HALVES_*` memengaruhi translasi | Kabut/kaca/rambut kehilangan seluruh cahaya volume | Ya (parsial): `ALPHA_LIGHT=0.25`; backport volumetric HLSL **TAHAN** | Tinggi |
| fog | Dithered volumetric/aerial | Kabut memakai volume alpha; efektif tanpa cahaya volume; `AMBIENT_SKY=0.36,0.01,0.4` (`P:crates/winmac-gpu/src/alpha_light.rs:9-13`; `P:tools/macos/play-main-mac.sh:72`) | Fog tiles `larpcity/larp#2998` tidak ada (butuh `by_hash`) | Ya (parsial) | Rendah–sedang |
| partikel | Dithered + temporal cleanup | Tidak ada switch kualitas; cahaya partikel dari volume alpha (efektif 0); `HALVES_*` memperbaiki kedip emitter (`P:crates/winmac-gpu/src/alpha_light.rs:1-13`; `P:crates/winmac-gpu/src/mac_switches.rs:283-293`) | Partikel tanpa cahaya volume; `pairs.rs` tidak ada | Ya (parsial) | Sedang–tinggi |
| crowd | Simulasi utuh, kepadatan turun dinamis | User "Default"; efektif **0.5** (`P:tools/macos/play-main-mac.sh:91`; `P:crates/winmac-hle/src/population.rs:6-10,114-123`) | Separuh skala title; skala Series S sendiri tidak diketahui | Parsial | Tinggi (CPU + memori) |
| traffic | Simulasi utuh, kepadatan turun dinamis | User "Default"; efektif **0.5** (`P:tools/macos/play-main-mac.sh:91`; `P:crates/winmac-hle/src/population.rs:125-131`) | Sama dengan crowd | Parsial | Tinggi (CPU + memori) |
| tone/gamma | HDR/SDR 1080p + FSR 4.1; kurva `TIDAK TERVERIFIKASI` | `EXPOSURE_REALTIME=1`; lantai ambient 0,1 menggelapkan; tidak ada switch gamma (`P:tools/macos/play-main-mac.sh:73,65,208-211`) | Interior lebih gelap dari yang dimaksud kode | Ya | Sangat rendah |
| post-FX | Motion blur, heat haze, DoF, vignette, temporal | **Semua aktif**; opt-out `=0` (`P:crates/winmac-gpu/src/shader_cache.rs:759-774`; `P:apps/winmac/src/hooks.rs:316-347`) | Tidak ada selisih pada default | Sudah | Rendah–sedang |
| RT | **ON** (RTGI + RT reflections presisi rendah) | Efektif **`RAYS=0`**; stand-in aktif (`P:tools/macos/play-main-mac.sh:28-43`; `P:tools/macos/rays.sh`; `P:crates/winmac-gpu/src/mac_switches.rs:673-693`) | RT tidak ada sama sekali | Sangat terbatas; `RAYS=compute`/`1` lebih lambat (`KLAIM-KOMENTAR`) | Sangat tinggi |

### 4.5 Rantai precedence (urutan timpa)

| # | lapisan | mekanisme | bukti |
|---|---|---|---|
| 1 | GUI `WinMac.app` | Hanya kunci yang dipilih masuk `environment` ("Default" = kunci tidak dikirim); `extra` (Advanced) menimpa; `WINMAC_GPU=metal` dipaksa | `P:tools/macos/launcher/Launch.swift:139-152` |
| 2 | Env shell/GUI | Menang atas semua `d` | `P:tools/macos/play-main-mac.sh:4,11` |
| 3 | `repro-native.sh` | `d` untuk GPU, DLL bridge, `WINMAC_MSC_LIB`, `NATIVE_CLEAR_LOOPS 1`, `NATIVE_SSE4A 1`, `METAL_MEMLOG 1`, `TIME_STEP_MAX ""`, `METAL_TEX_MIP_DROP 0`; `--console "${WINMAC_CONSOLE:-series-s}"`. Jalan lebih dulu, jadi menang atas `play-main-mac.sh` | `P:tools/macos/repro-native.sh:11-26` |
| 4 | `rays.sh` / `rays-compute.sh` | Di-`source` sebelum blok default utama; `d WINMAC_RAY_SKIP 0`, `d WINMAC_AMBIENT ''`, `d WINMAC_ALPHA_LIGHT ''` membuat variabel terset kosong sehingga `d` berikutnya no-op | `P:tools/macos/rays.sh` (akhir berkas), `P:tools/macos/rays-compute.sh:20-22` |
| 5 | `play-main-mac.sh` | `d()` = set hanya bila belum terset (`${1+x}`); nilai kosong dianggap terset | `P:tools/macos/play-main-mac.sh:11` |
| 6 | `winmac.sh` + `WINMAC_SET` | Baris `NAME=value` dari `sets/<nama>.txt` hanya mengisi yang belum terset | `P:tools/macos/winmac.sh:64-89` |
| 7 | Kode Rust | `setting(value, default)`: `0` mati, `1` hidup, lainnya default; parser berbeda per switch | `P:crates/winmac-gpu/src/mac_switches.rs:1913-1920` |
| 8 | `settings.ini` (menu F10) | Opsi tersimpan (selain `default`) menang atas `WINMAC_*` terkait | `P:README.md:155-157`; `P:docs/tuning.md:213-218` |

Jebakan precedence yang terverifikasi di kode:

- **Berkas set kalah dari default skrip.** Urutan efektif: env user > `d` di skrip > `sets/*.txt`. Konsekuensi untuk F4: preset baru `sets/m5-16gb-seriess.txt` tidak bisa menimpa `ALPHA_LIGHT`, `AMBIENT_FLOOR`, densitas, atau `DRAW_SCALE` yang sudah di-`d` oleh `play-main-mac.sh`. Override seperti itu harus diekspor oleh `play-m5.sh` sebelum memanggil `repro-native.sh`.
- `RAYS` default: `rays_default=1` hanya bila ada `shaders/replace/*.compute.views` di tingkat atas atau `WINMAC_SHADER_REPLACE_DIR` (`P:tools/macos/play-main-mac.sh:28-31`). Di `polarized` `.views` ada di `shaders/replace/rt/`, jadi efektif `RAYS=0`.
- `WINMAC_TIME_STEP_MAX`: `play-main-mac.sh:84` memberi `0.25`, tetapi `repro-native.sh:22` sudah set kosong lebih dulu, jadi efektif kosong.
- `crate::switch::on()` memperlakukan kosong/`true`/`yes`/`2` sebagai hidup (`P:crates/winmac-gpu/src/switch.rs:14-16,41-42`), sedangkan `setting`/`is_ok_and(== "1")` memperlakukan kosong sebagai mati.
- `WINMAC_UPSCALER_MODE`: `P:` memakai `d` (kosong tetap kosong, `render_mode` keluar tanpa mengubah ukuran, `P:apps/winmac/src/hooks.rs:388-391`); `W:` memakai `export ${:-balanced}` (`W:tools/macos/play-main-mac.sh:20`).
- `play-logged.sh` memaksa `WINMAC_METAL_HITCH_MS=100` bila tidak diset (`P:tools/macos/play-logged.sh:14`); default bridge tanpa env adalah 50 (`P:crates/winmac-gpu/src/metal/mod.rs:564-575`).

### 4.6 Inventaris default `tools/macos/play-main-mac.sh` (`P:`, semua `d` per baris)

Kolom kondisi: `-` = selalu; `metal` = hanya `WINMAC_GPU=metal` (blok baris 99–251; `repro-native.sh` selalu set metal).

| baris | switch = default | kondisi / catatan |
|---|---|---|
| 17 | `WINEMSYNC=1` | - |
| 20 | `WINMAC_UPSCALER_MODE=balanced` | - (GUI "Balanced (58%)") |
| 28-43 | `RAYS` default `0`/`1` (§4.5) | metal; `0` lewati; `compute` source `rays-compute.sh`; lainnya source `rays.sh` dan `exit 1` bila `WINMAC_SHADER_REPLACE` kosong |
| 44 | `PATCH_MASKED=all`, `FAULT_TRACKING=1` | - |
| 45-47 | `HALVES_LOCAL=1`, `HALVES_SHARED_LDS=1`, `HALVES_EXCHANGE=1`, `HALVES_WALK=1`, `GUARD_LOOKUP=1`, `AMBIENT=estimate` | - (`AMBIENT` no-op bila `rays.sh` sudah set kosong) |
| 49-54 | `METAL_AMBIENT_RECIP=1`, `METAL_AMBIENT_SHADE=1`, `METAL_AMBIENT_LARGE_GROUPS=1`, `METAL_AMBIENT_UNROLL=1` | metal dan `AMBIENT=estimate` |
| 55-56 | `MAPDATA_BUDGET=40`, `COPY_ORDER=split`, `BATCH_CLAMPS=1` | - |
| 60-64 | `HEAP_LOCKS=1`, `HEAP_SYNC_THREADS=4`, `ASYNC_SUBMIT=1`, `ASYNC_PREWARM=1`, `ASYNC_HEAP_SYNC=1`, `ASYNC_SIGNALS=1`, `ASYNC_SETTLE_ALL=1`, `ALIAS_BUFFERS=1`, `CENSUS_FAST=1`, `CENSUS_BATCH=1` | - |
| 65 | `SHADER_OPT=64`, **`AMBIENT_FLOOR=0.1`** | - |
| 66 | `PLACED_TWIN=1`, `AMBIENT_REFLECT_FLOOR=0.15` | - |
| 67 | `SKIP_PIPELINES=''`, `HALVES_WHOLE_WAVE=1` | - |
| 68 | **`ALPHA_LIGHT=0`**, **`RAY_SKIP=activate,shadow`** | - (no-op bila `RAYS=1`/`compute`) |
| 69-73 | `NULL_PAGE=1`, `METAL_BC_CASTS=1`, `DSTORAGE_ORDER=1`, `AMBIENT_SKY=0.36,0.01,0.4`, `HEAP_SYNC_FAST=1`, `EXPOSURE_REALTIME=1` | - |
| 76-77 | `VIEW_INLINE=all`, `HALVES_LDS_ROUNDS=1`, `PLACED_AT_ONCE=keep` | - |
| 78-87 | `INPUT_LATCH=1`, `INPUT_REFOCUS=1`, `KEYMAP=pc`, `INPUT_WATCH=1`, `STICK_DEADZONE=0.15`, `TIME_STEP_MAX=0.25`, `DESCRIPTOR_AS_DATA=1`, `PAD_REARM=1`, `PAD_RUMBLE=0`, `SLOT_STEPS=batch`, `QUAD_SWAP=1`, `VETTED_PAGES=1`, `WATCH_RUNS=1` | `TIME_STEP_MAX` ditimpa kosong oleh `repro-native.sh` |
| 91-92 | **`CROWD_DENSITY=0.5`, `TRAFFIC_DENSITY=0.5`, `DRAW_SCALE=0.7`** | - |
| 94 | `KEYS=20:Enter,30:Enter,40:Enter` | - (`WINMAC_KEYS=` mematikan) |
| 96 | `PRESENT_PLANE=0`, `PRESENT_COMPOSITE=1` | hanya bila argumen berisi `series-s` |
| 105 | `BIAS_AS_GRADIENTS=0` | metal dan `METAL_NATIVE_SAMPLES=1` |
| 107-113 | `METAL_BUDGET_GB = 0.45 × RAM`, `METAL_MEMLOG=1`, `METAL_TEX_MIP_DROP=0` | metal dan RAM ≤ 32 GiB; 16 GiB → `7.2` |
| 117-246 | `METAL_CONCURRENT_RUN=128`, `NO_APP_NAP=1`, `SHADOW_SLABS=1`, `SHADOW_REFRESH=shown`, `BUFFER_CACHE=1`, `DRAIN_BEFORE=4fb41636:cut`, `CONSERVATIVE_HIZ=1`, `RESIDENCY_QUEUE=1`, `ASYNC_RESIDENCY=1`, `RESIDENCY_DETACH=1`, `LAZY_RESIDENCY=1`, `SERIAL_COMPUTE=direct`, `DIRECT_INDIRECT_COMPUTE=1`, `MESH_N00=1`, `INT_CLEARS=1`, `DEPTH_PLANE_COPY=1`, `WRAP_RETRY=1`, `COMPILE_RETRY=1`, `HALVES_EXEC_BALLOT=1`, `LIVE_BUDGET=1`, `METAL_HELD_POLL=1`, `REWRITE_TRAPS=1`, `DSTORAGE_UNSTAGED=1`, `WATCH_SUBPAGES=1`, `METAL_TRACK_LEVELS=1`, `SUBRENDER_WORKERS=8`, `METAL_RT_COMPRESS=1`, `FIDELITYFX_METALFX=temporal`, `METALFX_FG=1`, `METAL_WRAP_FAST=1`, `SETTINGS_MENU=1`, `METAL_TARGET_EVICT=1`, `METALFX_FG_CLEAN=1`, `WATCH_STRIPES=1`, `METAL_RETINA=1`, `METAL_MIP_COPY_WHOLE=1`, `MIPS_ON_CARD=1`, `METAL_ALIAS_SHARE=1`, `PAGER_ARENA=1`, `METAL_RESIDENCY_KEEP=250`, `METAL_VIEW_CACHE=1`, `METAL_PLACED_CACHE=1`, `METAL_AMORTIZE_VIEW_PRUNE=1`, `METAL_CLEAN_VERIFY=1` | metal. Sebagian nama memakai awalan `WINMAC_METAL_`; baris per switch: 141-142 hiz/drain, 158-159 compute, 165 depth plane copy, 188 RT compress, 192 upscaler, 196 FG, 207 target evict, 212 FG clean, 231 alias share, 236 pager arena |
| 247-250 | Sengaja **tidak** diset: `METAL_VIEWED_SCAN`, `METAL_LATE_ENTRIES`, `APU_ASYNC`, `DSP_ASYNC`, `DSP_RAMP`, `AUDIO_PRIORITY`, `PROCESS_PRIORITY`, `BCPACK_FAST` | komentar |
| 254-256 | Peringatan wire limit (RAM ≥ 48 GB) | tanpa efek |
| 257 | `exec winmac.sh run --execute "$exe" "$@"` | - |

`tools/macos/repro-native.sh` (`P:`): baris 12 `WINMAC_GPU=metal`; 13-14 DLL bridge dan `WINEDLLPATH`; 15 `WINMAC_MSC_LIB` ke `libmetalirconverter.dylib` di `target/wine-cx/lib/external/D3DMetal.framework`; 16 `NATIVE_CLEAR_LOOPS=1`; 17 `NATIVE_SSE4A=1`; 18 `METAL_MEMLOG=1`; 22 `TIME_STEP_MAX=""`; 23 `METAL_TEX_MIP_DROP=0`; 26 `--console "${WINMAC_CONSOLE:-series-s}"`. `W:` menambah blok `WINMAC_FSR4` (`W:tools/macos/repro-native.sh:10-30`).

### 4.7 Switch translasi `crates/winmac-gpu/src/mac_switches.rs` (`P:`, 2463 baris)

Isinya switch translasi shader dan sinkronisasi CPU, bukan kualitas visual. Default kode: mati kecuali dinyatakan.

| switch (baris fungsi) | default kode | efektif dengan `play-main-mac.sh` |
|---|---|---|
| `EARLY_DEPTH` (16-19) | hidup di bawah Wine; `0/1` menimpa | hidup |
| `ATOMIC_LOCK_WRITERS` (35-47, 1633-1638) | hidup di bawah Wine; `helpers` sebagian | hidup |
| `QUICK_SYNC` (60-82) | hidup di bawah Wine; `maps`/`views` sebagian | hidup |
| `SHADER_OPT` bit 64 / `wide_loads` (869-900) | mati; tanpa env hidup di Metal | `64` (hidup) |
| `HALVES_EXCHANGE` (111) | mati | `1` |
| `HALVES_WALK` (426-446) | mati; butuh `EXCHANGE=1` | hidup |
| `HALVES_WHOLE_WAVE` (294) | mati; `_LDS` ikut profil title | hidup |
| `HALVES_LDS_ROUNDS` (157) | mati | `1` |
| `HALVES_EXEC_BALLOT` (234) | mati | `1` (metal) |
| `QUAD_SWAP` (1000) | mati | `1` |
| `COPY_ORDER` (461-504) | mati; `split` / `split:<bytes>` | `split` |
| `BATCH_CLAMPS` (516-551) | mati; `1`/`hoist` | `1` |
| `CENSUS_FAST` / `CENSUS_BATCH` (1024, 1095) | mati | `1` / `1` |
| `METAL_BC_CASTS` (1121) | mati; butuh Wine | `1` |
| `HEAP_SYNC_FAST` (1211) | mati | `1` |
| `PLACED_AT_ONCE` (1354) | `Off`; `1/keep/all/read` | `keep` |
| `VIEW_INLINE` (1407) | `Off`; `1`, `all` | `all` |
| `HEAP_LOCKS`, `HEAP_SYNC_THREADS`, `ASYNC_HEAP_SYNC` (1644-1671) | mati / 1 thread | `1`, `4`, `1` |
| `UAV_SIZE_LEVEL0` (373-420) | mati; dari profil title `[shaders]` | `TIDAK TERVERIFIKASI` (bergantung profil user) |
| `HALVES_LDS_ORDER`, `HALVES_ACROSS`, `HALVES_ORDER`, `FAST_MATH`, `HALVES_FAST_FIRST`, `FAST_FLUSH`, `HALVES_UNIFORM_STRICT`, `METAL_TYPED`+`_FOLD`, `DISPATCH_CLAMPS`, `DISPATCH_BATCH`, `BVH_MISS`, `STRUCTURE_VIEWS`, `BVH_BRANCH`, `METAL_RT*`, `CODE_TABLE_LOADS`, `CROSS_PAGE_READS`, `SHADER_CLEAN`, `F16_HOST` (wajib tetap mati, `:972-982`), `SYNC_EPOCH`, `TEXTURE_WORKERS`, `WIDENED_IN_PLACE`, `SNAPSHOT_SPANS`, `COPY_BACK_SPANS`, `FLUSH_OVERLAPPING`, `WITHHELD_COPIES`, `ALIAS_PHYSICAL` | mati | mati (kecuali `RAYS` menyetel BVH/RT) |

Kunci cache: tiap switch hidup menambah komponen ke kunci shader cache (`P:crates/winmac-gpu/src/mac_switches.rs:1951-1992`). Mengubah `EARLY_DEPTH`, `LOCK_WRITERS`, `LDS_ORDER`, `EXCHANGE`, `UAV_SIZE_LEVEL0`, `WALK` memicu translasi ulang penuh.

Switch opt-in yang dibawa `6feb802` dan **default mati** di kode serta tidak diset launcher: `WINMAC_METAL_UNZERO_RT` (`P:crates/winmac-gpu/src/resource.rs:818-820`), `WINMAC_LAZY_TARGETS` (`P:crates/winmac-gpu/src/metal/texture.rs:1703-1704`), `WINMAC_METAL_NARROW_BARRIERS` (`P:crates/winmac-gpu/src/list/metal.rs:2327-2328`), `WINMAC_CLAMP_IDLE_PRIO` (`P:crates/winmac-hle/src/modules/kernel.rs:412`). `WINMAC_FG_PACE_GPU`, Game Mode, P-core QoS dan auto-fullscreen juga opt-in (§5.2).

### 4.8 Tabel audit semua default switch yang memengaruhi gambar (preset user vs efektif)

"Bukti bottleneck" berupa kutipan komentar kode/dokumen (`KLAIM-KOMENTAR`), bukan pengukuran. Semua "pemulihan tanpa rugi FPS" adalah `HIPOTESIS` kecuali dinyatakan lain.

| nama | default (user vs efektif + precedence) | pengorbanan visual | bukti bottleneck | akar masalah sebenarnya | pemulihan tanpa rugi FPS | dimensi fidelity | ID bug |
|---|---|---|---|---|---|---|---|
| `WINMAC_CONSOLE` / `--console` | User: GUI "Series S (default)"; efektif `series-s` via `repro-native.sh:26`; CLI mentah `SeriesX` (`P:apps/winmac/src/main.rs:136`); env user > GUI | Output maks 1080p, render ≤ 2/3, memori title Series S | `P:README.md:95` "Series X is untested" | Mengikuti perangkat konsol; title memilih setting menurut device type | Tidak ada (Series X belum diuji) | resolusi | B10 |
| `UPSCALER_MODE` (58 %) | User "Balanced (58%)"; efektif `balanced` bila hash build cocok `b99f876b…` | Render 1120×624 lalu upscale | `P:README.md:196` | Beban GPU resolusi internal | 59–66 % tersedia (`P:tools/macos/launcher/Launch.swift:36`); biaya `BELUM TERUKUR` | resolusi | B10 |
| `FIDELITYFX_METALFX=temporal` | User "Upscaler"; efektif `temporal` | Softness/ghosting temporal | `P:tools/macos/play-main-mac.sh:189-192` | Upscaler temporal butuh history | Reset mengikuti flag title (§5.3); tidak ada deteksi sendiri | post-FX, resolusi | B8 |
| `METALFX_FG` (+`_CLEAN`) | User "Frame generation"; efektif `1` (macOS 26+) | Artefak tepi saat pan cepat, frame nyata telat | `P:tools/macos/play-main-mac.sh:193-196,208-212` | Interpolasi dari depth/MV | W menambah `FG_PRESERVE`, `FG_GUARD` (`W:tools/macos/play-main-mac.sh:226-227`) | post-FX | B3, B5 |
| `DRAW_SCALE` | User "Default"; efektif **0.7**; README contoh 0.5 | Objek jauh muncul lebih lambat | `P:crates/winmac-hle/src/population.rs:12-21` | Skalar jarak detail title | Naik 0,8–1,0 menambah beban (`HIPOTESIS`) | draw distance/LOD | B9, B7 |
| `CROWD_DENSITY` | User "Default"; efektif **0.5** | Separuh kerumunan | `P:tools/macos/play-main-mac.sh:88-91` | Jumlah entitas | Naik bertahap (`HIPOTESIS` rugi CPU) | crowd | B7 |
| `TRAFFIC_DENSITY` | User "Default"; efektif **0.5** | Separuh kendaraan | sama | Jumlah entitas | sama | traffic | B7 |
| `METAL_TEX_MIP_DROP` | User "Default"; efektif `0` (`repro-native.sh:23`, `play-main-mac.sh:113`) | Tidak ada pada 0 | `P:crates/winmac-gpu/src/metal/texture.rs:2628-2631` | Memori | Sudah 0 | mip | B10 |
| `KEPT_MIPS_MB` | Efektif dinamis 128–512 MiB; `16gb` → 320 | Pop-in tekstur sesudah menoleh | `P:tools/macos/sets/16gb.txt:22-26` (`KLAIM-KOMENTAR`: hit 53–71 % vs 22–38 %, fps setara) | Cache mip tersimpan kecil | `16gb` (320) sudah memulihkan | mip | B9 |
| `MIP_BIAS` | Mati (tidak diset) | Tekstur lebih buram sesudah upscale | `P:crates/winmac-gpu/src/mip_bias.rs:1-12` | LOD dari ukuran render internal | `auto-soft` (`HIPOTESIS` biaya kecil) | mip, AF | B10 |
| `HEAT_HAZE`, `DEPTH_OF_FIELD`, `VIGNETTE`, `AIM_VIGNETTE`, `DARK_EDGES` | Aktif (tidak di-strip) | Tidak ada pada default | `P:crates/winmac-gpu/src/shader_cache.rs:759-774`; `P:apps/winmac/src/hooks.rs:316-347` | Opt-out hemat shader | Tidak perlu | post-FX | B10 |
| `ALPHA_LIGHT` | Tidak terlihat; efektif **`0`** (`RAYS=0`) | Kabut, kaca, rambut, partikel kehilangan seluruh cahaya volume | `P:crates/winmac-gpu/src/alpha_light.rs:27-28` | Tanpa BVH ray miss mengambil sky | `0.25` (pass sama, `HIPOTESIS` FPS netral) | volumetrics, fog, partikel | B1 |
| `AMBIENT` (`estimate`) | Efektif `estimate` | Cahaya tidak langsung perkiraan | `P:crates/winmac-gpu/src/ambient_estimate_set.rs:117-122` | Stand-in rays | `RAYS=compute`/`1` lebih lambat (`KLAIM-KOMENTAR`, `P:docs/tuning.md:77`) | AO, volumetrics | B1, B6 |
| `AMBIENT_FLOOR` | Efektif **`0.1`** (kode 0.3) | Ruang tertutup lebih gelap | `P:crates/winmac-gpu/src/ambient_estimate_set.rs:107,117-122`; `P:docs/macos.md:377` | Lantai diturunkan 3× | Kembali `0.3` (`HIPOTESIS` FPS netral) | AO, tone/gamma | B1 |
| `AMBIENT_REFLECT_FLOOR` | Efektif `0.15` (kode 0) | Refleksi logam tidak hitam | `P:crates/winmac-gpu/src/ambient_estimate_set.rs:130-152` | Logam hanya dapat cahaya refleksi | Tidak perlu | SSR | B1 |
| `AMBIENT_SKY` | Efektif `0.36,0.01,0.4` | Warna langit stand-in | `P:tools/macos/play-main-mac.sh:72` | Stand-in | Rumus tidak diaudit | fog, volumetrics | B1 |
| `RAY_SKIP` | Efektif **`activate,shadow`** | Shadow ray lampu lokal dan pilihan ray probe hilang | `P:crates/winmac-gpu/src/ray_skip.rs:59-64,108-121` | BVH tidak dibangun | `0` berisiko kilat putih per tile (komentar); pemulihan nyata hanya `RAYS=1/compute` | shadow cascade, RT | B6 |
| `RAYS` | User "Automatic"; efektif `0` | Tanpa ray | `P:tools/macos/play-main-mac.sh:28-31`; `START HERE.txt` "No rays = highest fps" | — | `compute`/`1` lebih lambat (`KLAIM-KOMENTAR`) | RT, SSR, AO | B6, B37 |
| `DRAIN_BEFORE`, `CONSERVATIVE_HIZ` | Efektif `4fb41636:cut`, `1` | Pop-in pohon/bangunan jauh diperbaiki | `P:tools/macos/play-main-mac.sh:136-142` | Cull meshlet membaca jumlah grup basi | Sudah diterapkan | draw distance/LOD | B9 |
| `EVICT_HEAP_UAV`, `RAM_LOW/FREE`, `SPILL_SHADERS` | Hanya `WINMAC_SET=16gb` | Tekstur UAV bisa null sementara (jalur host D3D12) | `P:tools/macos/sets/16gb.txt:15-21`; `P:crates/winmac-gpu/src/resource.rs:1990` | Tekanan memori | `EVICT_HEAP_UAV` no-op di Metal (`HIPOTESIS` dari grep pemakai) | mip | B1, B2 |
| `UNZERO_RT`, `LAZY_TARGETS`, `NARROW_BARRIERS`, `CLAMP_IDLE_PRIO` | Mati di kode dan skrip | Tidak ada pada default | `P:crates/winmac-gpu/src/resource.rs:818`; `P:crates/winmac-gpu/src/metal/texture.rs:1703`; `P:crates/winmac-gpu/src/list/metal.rs:2327`; `P:crates/winmac-hle/src/modules/kernel.rs:412` | Opt-in | n/a | n/a | B2 (hanya bila dinyalakan) |
| `METAL_RT_COMPRESS` | Efektif `1` (`P:tools/macos/play-main-mac.sh:188`) | RT bisa dibuat ulang tanpa isi bila resource alias butuh shader write | `P:crates/winmac-gpu/src/metal/texture.rs:1874-1886,2362-2380` | Remake tekstur | Uji A/B `=0` | — | B19, B2 |
| `METAL_RETINA` | `1` | Layar hitam di satu Mac dilaporkan | `P:tools/macos/play-main-mac.sh:217-219` | Drawable | `0` bila hitam | resolusi | B10 |
| `KEYS` | `20:Enter,30:Enter,40:Enter` | Tidak ada | `P:tools/macos/play-main-mac.sh:93-94` | Lewati layar awal | `WINMAC_KEYS=` bila menu terganggu | — | B11 |
| `TIME_STEP_MAX` | Efektif kosong | — | `P:tools/macos/repro-native.sh:19-22` | — | — | — | B11 |
| SSR, AO, air, partikel | Tidak ada switch | — | grep tanpa hasil | — | — | SSR, AO, partikel | B10 |

### 4.9 Fungsi asli switch kunci di kode (ringkas, 18 item Task 7)

1. **`WINMAC_CONSOLE` / profil `series-s`**: bukan variabel Rust; hanya skrip/GUI (`P:tools/macos/repro-native.sh:26`, `P:tools/macos/launcher/Launch.swift:10,31,102`). Tidak ada berkas "profil series-s". Yang ada `enum Console { SeriesX, SeriesS }` (`P:apps/winmac/src/main.rs:158-162`; `P:crates/winmac-gpu/src/console.rs:8-13`). `SeriesS` mengubah: device type `0x60` vs `0x64` (`P:crates/winmac-hle/src/modules/xsystem.rs:164-168`); pembagian memori title (`P:crates/winmac-gpu/src/console.rs:22-27`, dipakai `xmem.rs:2080,2103`, `dxgi.rs:156`); CU 20 vs 52 (`console.rs:30-35`); output maks 1920×1080 (`P:crates/winmac-loader/src/resolution.rs:181-183`); `WINMAC_RENDER_SCALE` dibatasi 2/3 dan area 1707×960 (`P:crates/winmac-game/src/hooks.rs:183,189`); `PRESENT_COMPOSITE` default hidup (`P:crates/winmac-gpu/src/composite.rs:13-27`); GUI menolak 1440p/2160p selain Series X (`Launch.swift:101-103`). Apakah title mengubah kualitas menurut device type: `TIDAK TERVERIFIKASI`.
2. **`DRAW_SCALE`**: mengalikan satu global `f32` title ("world detail distance scale", `P:crates/winmac-hle/src/population.rs:12-18`); rentang 0,2–1,5, nilai 1 diabaikan (`:27,191`); thread `winmac-detail` menulis ulang tiap 16 ms (`:232-253`); lokasi global dari tabel hook (`P:apps/winmac/src/hooks.rs:206-220`). Bukan frustum/occlusion culling.
3. **`CROWD_DENSITY`**: detour 3 getter densitas kerumunan, `xmm0` dikali skala; skala dibatasi maks 1 (`population.rs:6-10,119-121`); gagal detour → skala 1 (`:103-111`).
4. **`TRAFFIC_DENSITY`**: 2 getter kendaraan (jalan dan parkir) (`population.rs:125-131`; `P:docs/tuning.md:204`).
5. **`METAL_TEX_MIP_DROP`**: melewati 0–3 mip terhalus pada tekstur 2D/2D-array sampel sisi ≥1024 dengan sisa ≥4 level; bukan RT/multisample (`P:crates/winmac-gpu/src/metal/texture.rs:2628-2645`); salinan GPU yang menyebut level terbuang membuat tekstur dibuat ulang utuh (`:2647-2660`).
6. **`KEPT_MIPS_MB`**: tanpa nilai: `target/24` dijepit 128–512 MiB (`P:crates/winmac-gpu/src/mips.rs:1638-1640`); pressure ≥2 → maks 64 MiB; di atas target governor → 3/4, lantai 192 MiB (`:1647-1656`). Governor default mati (`P:crates/winmac-gpu/src/metal/governor.rs:117-120`), jadi pada run default batas bisa jatuh ke 128 MiB. Nilai `target` runtime `TIDAK TERVERIFIKASI`.
7. **`RENDER_SCALE`**: detour `frame_upscaler_fsr_render_size`; `performance 0.50`, `balanced 0.58`, `quality 2/3`, `native 1.0`, angka/persen; jepit 0,50..(2/3 di Series S tanpa `RENDER_SCALE_UNCAP`) (`P:crates/winmac-game/src/hooks.rs:162-185`); grid 16 px (`:207-215`). Berbeda dari `UPSCALER_MODE` (58–66 %, terkunci hash build, `P:apps/winmac/src/hooks.rs:355-360,397`).
8. **`MIP_BIAS`**: bias LOD sampler Metal; `auto` = `log2(render_w/output_w) - 1`, `auto-soft` = `log2(...)`, atau offset; sampler komparasi/min-max/point/flat-LOD tidak disentuh (`P:crates/winmac-gpu/src/mip_bias.rs:1-12,98-106`). Default `Mode::Off`.
9–11, 13. **`HEAT_HAZE`, `DEPTH_OF_FIELD`, `VIGNETTE`, `DARK_EDGES`**: strip di terjemahan shader hanya untuk shader yang cocok `postfx_strips_for`, hanya bila `0|off|false` (`P:crates/winmac-gpu/src/shader_cache.rs:759-794`); mengubahnya membuat kunci cache terpisah (`:796-807`).
12. **`AIM_VIGNETTE`**: patch kode title `jne rel8` → `jmp rel8` dengan verifikasi byte (`P:apps/winmac/src/hooks.rs:316-347`).
14. **`ALPHA_LIGHT`**: volume cahaya alpha 32×16×64 `R11G11B10_FLOAT` dari ray tracing dibersihkan (`0`) atau dikali (`0.25`) sesudah `CS_SpatialFilterAlpha` (`P:crates/winmac-gpu/src/alpha_light.rs:1-24`; `P:crates/winmac-gpu/src/alpha_light_set.rs:31-53`). Komentar sumber: tanpa `0` interior tampak berkabut terang; dengan `0` darkest 1 %/5 % turun 33/38 → 8/10 (`alpha_light.rs:9-13`). `1.0`/kosong/`off` = mati.
15. **`AMBIENT_FLOOR`**: cahaya minimum untuk yang tidak terlihat di layar (`P:crates/winmac-gpu/src/ambient_estimate_set.rs:106-128`); ruang tanpa jendela/lampu "settles at black" tanpa lantai (`:117-122`).
16. **SSR**: tidak ada switch; refleksi stand-in lewat `AMBIENT_REFLECT`/`AMBIENT_REFLECT_FLOOR`.
17. **AO**: tidak ada switch; diganti `AMBIENT=estimate` (grid 160×90 + rata-rata lambat; `AMBIENT_MIX`, `AMBIENT_LEFT`, `AMBIENT_SKY`, `ambient_estimate_set.rs:25-60`).
18. **Air & partikel**: tidak ada switch kualitas. Air lewat shader translasi dan copy mip penuh (`P:crates/winmac-gpu/src/metal/texture.rs:2647-2649`); partikel bagian dari volume alpha; `HALVES_*` memperbaiki kedip emitter (`P:crates/winmac-gpu/src/mac_switches.rs:283-293`).

### 4.10 Preset `16gb` asli WinMac `v0.1.6` vs `polarized`

- `tools/macos/sets/16gb.txt` **identik byte-per-byte** di `P:` (`6feb802`) dan `W:` (`781f76d`). Bukti ganda: `diff -u` kosong (Task 2/7/9) dan `L:preflight.log` mencatat SHA-256 sama `352d18be1892c0949334fe0a882538438ac92e0b4fc47cd463b2d186e24c96cb` untuk kedua berkas. `L:version-before.log`: "switch set 16gb" memuat delapan variabel; versi aplikasi awal `winmac 0.1.1`.
- Isi aktif (`:13-27`): `WINMAC_PATCH_MASKED=all`, `WINMAC_FAULT_TRACKING=1` (sama dengan default skrip), `WINMAC_NO_HANG_WATCHDOG=1`, `WINMAC_RAM_LOW=0.15`, `WINMAC_RAM_FREE=0.20` (tekstur host dilepas di bawah 15 % RAM bebas sampai 20 %, `P:crates/winmac-gpu/src/resource.rs:2240-2275`), `WINMAC_EVICT_HEAP_UAV=1` (`:20`, jalur host D3D12), `WINMAC_SPILL_SHADERS=1` (`:21`, container shader di disk sampai ditranslasi, `P:crates/winmac-gpu/src/pipeline.rs:1405`), `WINMAC_KEPT_MIPS_MB=320` (`:27`).
- Preset ini **tidak** mengatur densitas, `DRAW_SCALE`, upscaler, FG, atau RT; nilai itu datang dari `play-main-mac.sh`. Preset tidak otomatis (`P:README.md:140`); dipilih lewat GUI "Memory preset" (`P:tools/macos/launcher/Launch.swift:69`) atau `WINMAC_SET=16gb`.
- Perbedaan `W v0.1.6` vs `P` ada di skrip dan kode, bukan di preset:

| switch / perilaku | `W` v0.1.6 | `P` | implikasi M5 16 GiB Series S |
|---|---|---|---|
| `UPSCALER_MODE` (`W:tools/macos/play-main-mac.sh:19-20`) | `export ${:-balanced}` | `d ... balanced` | Beda hanya untuk input kosong |
| `METAL_AMBIENT_DEPTH_CACHE=1` (`W:53`) | baru | tidak ada | Cache depth 160×90 (56,25 KiB) untuk ambient (`KLAIM-KOMENTAR` hemat GPU); butuh kode bridge W |
| `ONE_PAD` (`W:85`) | `1` kecuali `KEYMAP=xbox` | tidak diset (kode ada) | Keyboard+mouse tetap aktif saat pad tersambung |
| `KEYMAP=xbox` (`W:82-83`) | `pc`/`xbox`/`legacy`; lepas kursor **F6** | `pc`/`legacy`; **F8** | Beda tombol lepas mouse |
| `AUDIO_STEADY=1` (`W:104`) | baru | tidak ada | Ulangi buffer spatial audio tiap 1 ms sampai 40 ms |
| `AUDIO_PRIORITY=1`, `PROCESS_PRIORITY=1` (`W:110-111`) | hidup | sengaja mati (`P:tools/macos/play-main-mac.sh:247-248`) | Klaim W: dengan 60 proses sibuk mixer 186–188 blok/s vs 90–150, fps 25 vs 14; tanpa beban sama 27,9 fps (`KLAIM-KOMENTAR`) |
| `PACKET_WINDOW=1`, `BIND_REUSE=1` (`W:113-114`) | baru | tidak ada | Butuh kode bridge W |
| `METALFX_FG_PRESERVE=1`, `METALFX_FG_GUARD=1` (`W:226-227`) | baru | tidak ada | Relevan `B3`; kode hanya di W |
| Blok `WINMAC_FSR4` (`W:tools/macos/repro-native.sh:10-30`) | ada | tidak ada | Tahan (`sahib453/WinMac#118`) |
| Launcher | +`Bindings`, `Controls`, `Update`, `update.sh`; menu FSR 4; opsi `PREWARM`, `KEYMAP=xbox`, `PROMPTS`, `HOST_PADS`, `ONE_PAD` | 5 berkas Swift + Icon | Jangan bawa `Update.swift`/`update.sh` (sumber `sahib453/WinMac`, `W:tools/macos/launcher/Update.swift:28,76`; `W:update.sh:37,45`) |
| `Cargo.toml` versi | `0.1.6` | `0.1.1` (`P:Cargo.toml:8`) | — |
| `Info.plist` ID | `com.sahib453.winmac.launcher` | sama | — |

---

## 5. Audit Metal M5, Frame Pacing & Present Pipeline (Task 6 + Task 8)

### 5.1 Cek lokal macOS/SDK/runtime & dokumentasi Apple

Mesin target (read-only, Task 6 + verifikasi sintesis):

- `sw_vers`: macOS **27.2.1** (`26B131`) (juga di `L:preflight.log`).
- `sysctl`: `hw.model Mac17,2`, `machdep.cpu.brand_string Apple M5`, `hw.memsize 17179869184` (16 GiB), `hw.ncpu 10` (4 P-core + 6 E-core).
- `system_profiler SPDisplaysDataType`: Apple M5, 10 core GPU, Metal 4, Built-in Liquid Retina XDR (3024×1964).
- SDK: `xcode-select -p` = `/Library/Developer/CommandLineTools`; `xcrun --show-sdk-version` = **27.2**. SDK terpasang: `MacOSX.sdk`, `MacOSX26.5.sdk`, `MacOSX26.sdk`, `MacOSX27.2.sdk`, `MacOSX27.sdk`. `swift --version` = Apple Swift **6.4.2** (`swiftlang-6.4.2.1.9`).
- Header `MetalFX.framework`: `MTLFXTemporalScaler.h`, `MTL4FXTemporalScaler.h`, `MTLFXFrameInterpolator.h` (`API_AVAILABLE(macos(26.0))`; properti `macos(27.0)`: `worldToViewMatrix`, `viewToClipMatrix`, `distortionTexture`, `requiresPrevColorTexture`), `MTL4FXFrameInterpolator.h` (`encodeToCommandBuffer:`).
- Alat yang **tidak ada** di CommandLineTools mesin ini (`L:preflight.log`): `xcrun: error: unable to find utility "xctrace"`, `"metal-shaderconverter"`, `"metal"`. Instruments Metal System Trace dan CLI MSC tidak tersedia tanpa Xcode penuh.

Dokumentasi Apple primer:

- [`MTLFXTemporalScaler`](https://developer.apple.com/documentation/metalfx/mtlfxtemporalscaler): input warna, depth, motion vector, jitter, opsional reactive/exposure. Tidak ada input disocclusion mask terpisah.
- [`MTLFXFrameInterpolator`](https://developer.apple.com/documentation/metalfx/mtlfxframeinterpolator) (macOS 26+) dan [`MTL4FXFrameInterpolator`](https://developer.apple.com/documentation/metalfx/mtl4fxframeinterpolator): satu frame sisipan (2×) dari `colorTexture`, `prevColorTexture`, `depthTexture`, `motionTexture`, `uiTexture` opsional (`uiTextureComposited`), `jitterOffsetX/Y`, `shouldResetHistory`, plus properti macOS 27.
- `CAMetalLayer`: [`displaySyncEnabled`](https://developer.apple.com/documentation/quartzcore/cametallayer/displaysyncenabled) (default `true`); [`maximumDrawableCount`](https://developer.apple.com/documentation/quartzcore/cametallayer/maximumdrawablecount) (default 3, hanya 2/3); [`allowsNextDrawableTimeout`](https://developer.apple.com/documentation/quartzcore/cametallayer/allowsnextdrawabletimeout) (default `true`, timeout 1 s); [`presentsWithTransaction`](https://developer.apple.com/documentation/quartzcore/cametallayer/presentswithtransaction) (default `false`).
- Pacing: [`present(at:)`](https://developer.apple.com/documentation/metal/mtldrawable/present(at:)), [`present(afterMinimumDuration:)`](https://developer.apple.com/documentation/metal/mtldrawable/present(afterminimumduration:)), [`CADisplayLink`](https://developer.apple.com/documentation/quartzcore/cadisplaylink) (`preferredFrameRateRange`), Game Mode lewat [`LSSupportsGameMode`](https://developer.apple.com/documentation/bundleresources/information-property-list/lssupportsgamemode).

MetalFX Frame Interpolation vs MVFG: runtime mesin ini mendukung `MTLFXFrameInterpolator` dan `MTL4FXFrameInterpolator` (`supportsFrameInterpolation=1`, `supportsMetal4FX=1`). Jalur default launcher `polarized` adalah MetalFX FG (`WINMAC_METALFX_FG=1`). MVFG (`mvfg2x`/`3x`/`4x`, compute shader forward-warping + worker `winmac-mvfg-present`) hanya aktif lewat `WINMAC_FG_MODE`. MetalFX FI hanya 2×; MVFG mendukung 2×/3×/4×.

### 5.2 Jalur present di ketiga repo

| aspek | `polarized` (`6feb802`) | `WinMac` (`781f76d`) | `vodka` (`8ae22b0`) |
|---|---|---|---|
| `displaySyncEnabled` & `maximumDrawableCount` | `P:tools/macos/metal-bridge.sh:1117-1118` (`NO` bila `WINMAC_METAL_DISPLAY_SYNC=0`, default `YES`); `:789-790` (`maximumDrawableCount = 3` bila `mfx_fg_enabled`). `allowsNextDrawableTimeout` & `presentsWithTransaction` tidak diset | `W:tools/macos/metal-bridge.sh:1106`; `:779-780` | Tidak ada Metal. D3D12 `SwapChain::Present` + `DXGI_SWAP_EFFECT_FLIP_DISCARD` + `DXGI_PRESENT_ALLOW_TEARING` (`V:crates/larp-gpu/src/host.rs:15372-15405, 16365, 16454`) |
| `presentAtTime` / `afterMinimumDuration` / `CADisplayLink` | `P:tools/macos/metal-bridge.sh:3398-3399, 4117-4118` (`presentDrawable:afterMinimumDuration:` untuk MVFG/MFX-FG; `presentDrawable:` tanpa FG). Tanpa `CADisplayLink`/`presentAtTime` | `W:tools/macos/metal-bridge.sh:2654, 2790-2791` (MFX-FG saja) | D3D12 `Present` (`V:crates/larp-gpu/src/dlssfg.rs:1359`, `host.rs:16365`) |
| Fullscreen / Game Mode / ProMotion | `P:tools/macos/metal-bridge.sh:1122-1133` (`WINMAC_METAL_FULLSCREEN=1`); `P:tools/macos/winmac.sh:124-159` (`WINMAC_GAME_MODE=1` via `gamepolicyctl`); `metal-bridge.sh:791-796` (`screen.maximumFramesPerSecond` → `mvfg_hz`) | Tidak ada | Tidak berlaku |
| Batas frame in-flight / fence | `P:crates/winmac-gpu/src/metal/queue.rs:290-317` (`PENDING_PRESENTS` maks 1); `P:tools/macos/metal-bridge.sh:486, 6865-6871, 7499-7514` (`cb_inflight`); `:3827-4121` (`submit_lock` + `MTLFence`/`MTLSharedEvent`); `P:crates/winmac-gpu/src/flights.rs` | `W:crates/winmac-gpu/src/host.rs:3117, 7299` | `V:crates/larp-gpu/src/framewaits.rs:16`, `dlssfg.rs:2675`, `host.rs:12203, 17300` |
| Polling `gameinput` | `P:crates/winmac-hle/src/modules/gameinput.rs:161, 680-685` (`POLL = 8 ms`) + `gameinput_mac.rs:79, 1015-1020` (`WINMAC_ONE_PAD=1`) | `W:crates/winmac-hle/src/modules/gameinput.rs:222, 768-773` (8 ms) | `V:crates/larp-hle/src/modules/gameinput.rs:93, 1646-1660` (8 ms) + `mnk.rs`, `playstation.rs` |
| `LOW_LATENCY`, spin/sleep, `FG_PACE_GPU`, QoS | `WINMAC_LOW_LATENCY=on\|boost` (`P:tools/macos/metal-bridge.sh:2399-2453`, tunggu maks 100 ms); `WINMAC_FRAME_SPIN_US` (`P:crates/winmac-gpu/src/frame.rs:28-74`); `WINMAC_FG_PACE_GPU=1` (`metal-bridge.sh:3629-3669`); `WINMAC_PCORE_QOS=1` (`:3608-3627`); `WINMAC_TASKPOLICY=1` (`P:tools/macos/winmac.sh:111-113`); `WINMAC_CLAMP_IDLE_PRIO=1` (`P:crates/winmac-hle/src/modules/kernel.rs:386-418`) | Tidak ada (0 hit untuk keenam flag) | `reflex.rs`, `framewarp.rs`; sleep+spin hardcode 1500 µs (`V:crates/larp-gpu/src/frame.rs:29-63`) |

### 5.3 Pemisahan tearing, judder, latency, ghosting

1. **Tearing (`B4`)**: hanya mungkin bila `displaySyncEnabled = NO` (`WINMAC_METAL_DISPLAY_SYNC=0`, `P:tools/macos/metal-bridge.sh:1118`). Default `YES`, jadi tearing tidak semestinya muncul pada konfigurasi default.
2. **Judder (`B4`)**: bisa terjadi walau VSync hidup ketika frame nyata atau batch `mvfg3x` tidak selaras dengan grid refresh ProMotion (8,33 ms di 120 Hz; `maxInterval` 41,67 ms). Penyebab yang mungkin: overshoot sleep OS (mitigasi `WINMAC_FRAME_SPIN_US`), drift wall-clock vs GPU finish (`WINMAC_FG_PACE_GPU=1`), atau `mvfg_worker` melewatkan frame sisipan saat batch baru sudah antre (`P:tools/macos/metal-bridge.sh:3421-3430`). Diukur lewat histogram frametime (bimodal), bukan dari video tearing.
3. **Latency (`B5`)**: dipengaruhi antrean frame (`PENDING_PRESENTS` maks 1 di `P:crates/winmac-gpu/src/metal/queue.rs:312`, `maximumDrawableCount = 3` saat FG di `metal-bridge.sh:790`), polling input 8 ms (`gameinput.rs:161`), dan penahanan frame nyata di belakang frame interpolasi (`mvfg_holds`). **Angka `+33 ms` untuk `mvfg3x` dan `−8–10 ms` untuk `mvfg2x` belum punya bukti pengukuran** (`BELUM TERUKUR`). README `polarized` (`P:README.md:39-40`) mengklaim +33 ms (3×) dan +25 ms (2×); klaim itu juga belum diverifikasi.
4. **Ghosting FG (`B3`)**: frame sisipan akibat forward warping MVFG (`mvfg_resolve`, `P:tools/macos/metal-bridge.sh:2886-3035`) atau `MTLFXFrameInterpolator` ketika MV salah/tidak sinkron di tepi objek cepat, disocclusion, atau transisi kamera tanpa reset (`fg_snap_reset=0`). MVFG reset hanya pada `fg_snap_reset`, `dt > 0.35`, `Δfov > 6.875°`, perubahan ukuran/format, dan `mvfg_cut_check` (`:2855, :3558`). `MTLFXFrameInterpolator` diset `jitterOffset=0` (`:3936-3937`) dan `uiTexture=nil` (`:3929-3982`).
5. **Ghosting temporal (`B8`)**: di `MTLFXTemporalScaler` (`K_TEMPORAL_UPSCALE`, `P:tools/macos/metal-bridge.sh:7295-7515`) pada frame nyata sebelum FG, akibat `jitterOffset`, `motionVectorScale`, `reactiveMaskTexture`, atau flag `reset` yang tidak akurat. Bit reset diteruskan dari deskriptor title (`P:crates/winmac-gpu/src/list/metal.rs:2208-2223`; bridge bit 16 `:7325`, `reset || just_created` `:7491`); exposure diberi 1×1 `R16Float` bila tidak ada agar tidak blackout karena `+Inf` (`:7477-7492`). Tidak ada deteksi ganti kamera milik `polarized`.
6. **HUD composite**: `P:crates/winmac-gpu/src/queue.rs:904-916` memisahkan `texture` (scene) dan `overlay` (`WINMAC_PRESENT_COMPOSITE`), lalu `P:crates/winmac-gpu/src/metal/queue.rs:291-318` → `P:crates/winmac-gpu/src/metal/mod.rs:698-722` (`PresentArgs.overlay`) → `P:tools/macos/metal-bridge.sh:1599-1606, 3499-3503` (`overlay_pipeline`). Interpolasi dijalankan pada scene saja, overlay digambar di atas setiap frame. Bila kamera HP dirender ke scene plane, artefak FG tetap mungkin.

### 5.4 Audit Metal `B1` / `B2` / `B6`

| ID | ringkasan klaim | status | bukti primer (`P:` @ `6feb802`) | analisis | bug |
|---|---|---|---|---|---|
| K1 | `ALPHA_LIGHT=0` di launcher | **BENAR** | `P:tools/macos/play-main-mac.sh:68`; sama di `W:tools/macos/play-main-mac.sh:69` | Bukan regresi fork | B1 |
| K2 | Komentar `alpha_light.rs:28` | **BENAR** (`:27-28`) | `P:crates/winmac-gpu/src/alpha_light.rs:26-28`; konteks `:9-13` | Nilai `0` dipilih sengaja melawan kabut terang interior | B1 |
| K3 | `ALPHA_LIGHT=0` membuat layar HP gelap total | **TIDAK TERVERIFIKASI** | Jalur `P:crates/winmac-gpu/src/list/metal.rs:1553-1597` (clear op 7 / scale op 10 `:1580-1583`); pemilihan program `alpha_light.rs:74-90` | Pass hanya untuk volume `CS_SpatialFilterAlpha` (`:78`). Bila layar HP emissive/UI, switch ini tidak berpengaruh | B1 |
| K4 | `AMBIENT_FLOOR=0.1` menggelapkan interior | **BENAR** (nilai) / **BERGESER** (mekanisme) | `P:tools/macos/play-main-mac.sh:65`; `P:crates/winmac-gpu/src/ambient_estimate_set.rs:107` (0.3), semantik `:109-112`; aktif via `AMBIENT estimate` (`play-main-mac.sh:47`) | Mekanisme terpisah dari volume alpha | B1 |
| K5 | `lazy_targets_enabled()` di `descriptor/metal.rs:2668` | **BERGESER** | Definisi `P:crates/winmac-gpu/src/metal/texture.rs:1697-1710`; pemanggil `P:crates/winmac-gpu/src/descriptor/metal.rs:2668` (`texture_entry` `:2662-2677`) | — | B1/B2 |
| K6 | RTT bisa jadi null view karena `LAZY_TARGETS` | **BENAR** mekanisme / kondisi **BERGESER** | `P:crates/winmac-gpu/src/descriptor/metal.rs:2665-2677`; null view baca 0 `:2308-2335`; bangun ulang `:1413-1421`, `:1905-1940`; pemicu `P:crates/winmac-gpu/src/metal/texture.rs:1931-1935` | Syarat: switch hidup, view bukan UAV, resource RT/depth/UAV (`texture.rs:1712-1714`), belum ada `MTLTexture` (`:1727-1741`). Tanpa syarat ukuran. Celah satu frame hitam `HIPOTESIS` | B1/B2 |
| K7 | `LAZY_TARGETS=1` aktif di jalur user | **SALAH** | Default mati `P:crates/winmac-gpu/src/metal/texture.rs:1697-1699`; 0 hit di launcher/preset; opt-in di `P:README.md:14,46` | — | B1/B2 |
| K8 | `EVICT_HEAP_UAV=1` di `16gb.txt` | **BENAR** | `P:tools/macos/sets/16gb.txt:20` | — | B1/B2 |
| K9 | `EVICT_HEAP_UAV` membuat SRV RTT null di Metal | **SALAH** | Pemakai tunggal `P:crates/winmac-gpu/src/descriptor/host.rs:2851`; definisi `P:crates/winmac-gpu/src/resource.rs:1990-1997`, kriteria `:1975-1985` (`#[cfg(windows)]`, `HostTexture`); Metal mematikan host `P:crates/winmac-gpu/src/metal/mod.rs:39-48` | No-op di Metal (`HIPOTESIS` dari grep pemakai) | B1/B2 |
| K10 | `UNZERO_RT=1` membawa sampah memori Metal | **SALAH** | `P:crates/winmac-gpu/src/resource.rs:802-826` (hanya melewati `write_bytes(0)` memori CPU guest, dipakai `:2788-2791`); RT Metal tidak diunggah dari memori title (`P:crates/winmac-gpu/src/metal/texture.rs:5-7, 88-90`) | Isi awal `MTLTexture` memang tak terdefinisi, tetapi sumbernya alokasi Metal | B2 |
| K11 | `NARROW_BARRIERS=1` ikut menyebabkan null view/hazard | **SALAH** (null view) / hazard **TIDAK TERVERIFIKASI** | `P:crates/winmac-gpu/src/list/metal.rs:2320-2334`, scope `:2428-2435`; barrier group title global `:2609-2614`, `:2633`; komentar `:2530-2532`; bridge `P:tools/macos/metal-bridge.sh:7248-7250` | Title memakai enhanced barrier group (scope 3 global); penyempitan hanya untuk `ResourceBarrier` lama | B2/B6 |
| K12 | Tidak ada tracking depth/color copy | **BERGESER** | Sinkron depth twin `P:crates/winmac-gpu/src/list/metal.rs:2397-2422`; `use_depth_twin` `:2200-2203`; depth plane copy D32S8↔D32 `:3114-3124` (default on `play-main-mac.sh:165`) | Celah konkret: **resolve MSAA dibuang** (`:3498-3505`), **copy tekstur yang tak bisa dijalankan GPU dibuang** (`:3463-3467`), **query occlusion selalu lolos** (`:3798-3812`) | B2, B14, B15, B16 |
| K13 | Readback grouping exposure (`skuza-oss/vodka#1048`) belum ada | **BENAR** (absen) / dampak **TIDAK TERVERIFIKASI** | `P:crates/winmac-gpu/src/texback.rs:1-3`, `P:crates/winmac-gpu/src/list/metal.rs:508-517` (opt-in `WINMAC_TEXTURE_BACK`); `P:crates/winmac-gpu/src/exposure_rate.rs:1` | — | B2 |
| K14 | MetalFX/MVFG tidak reset di kamera HP | **BERGESER** | `P:crates/winmac-gpu/src/list/metal.rs:2208-2223`; `P:tools/macos/metal-bridge.sh:7325, 7491, 7597, 3558, 3943` | Kode menghormati flag reset title; tidak ada deteksi kamera sendiri. Klaim benar hanya bila title tidak menyalakan bit reset (`TIDAK TERVERIFIKASI`) | B2/B3/B8 |
| K15 | `PRESENT_COMPOSITE=1` + `AMBIENT=estimate` → eksposur berkedip | Composite aktif **BENAR**; kausalitas **TIDAK TERVERIFIKASI** | `P:tools/macos/play-main-mac.sh:96`; `P:crates/winmac-gpu/src/composite.rs:17-27`; `console.rs:52-58` | Blend overlay terjadi sesudah lighting/eksposur | B2 |
| K16 | `PS_CB_SHADER_MASK` absen | **BENAR** (absen) / kausalitas B1 **TIDAK TERVERIFIKASI** | grep `0x13c\|SHADER_MASK` di `P:crates/winmac-shader/src` = 0 hit | — | B1, B20 |
| K17 | Metal tanpa `DepthBoundsTest` | **BENAR** | `P:docs/macos.md:221`; `P:crates/winmac-gpu/src/pipeline/metal.rs:195-256` tidak membaca `depth_bounds`; hanya dihitung `P:crates/winmac-gpu/src/native_metal.rs:856-858, 903-905`; `OMSetDepthBounds` (slot 68) tidak dioverride `P:crates/winmac-gpu/src/list/metal.rs:3815-3870` vs `P:crates/winmac-gpu/src/list.rs:1735-1740, 2277` | Draw dengan depth bounds jalan tanpa batas: cahaya/masker shadow bisa bocor (`HIPOTESIS`) | B6, B17 |
| K18 | Shadow kotak diperbaiki `pairs.rs` | **TIDAK TERVERIFIKASI** | `P:crates/winmac-shader/src/emit/bitcode/` hanya `opt/`, `opt.rs` | — | B6 |
| K19 | (baru) shadow lampu lokal dimatikan default | **BENAR** (kode) | `P:crates/winmac-gpu/src/ray_skip.rs:59-64, 65-71, 80, 104, 119-120, 211`; pemanggil `P:crates/winmac-gpu/src/list/metal.rs:2023`; launcher `play-main-mac.sh:68` | `CS_RaytraceShadows_Mixed` / `CS_TraceShadowRays` dilewati tiap frame saat BVH ditahan (default). Kompromi sengaja melawan kilat ubin putih | B6 |
| K20 | (baru) depth bias D24 bergeser | **BENAR** (kode) / dampak `HIPOTESIS` | D24 → `Depth32Float_Stencil8` (`P:crates/winmac-gpu/src/metal/format.rs:119-120`; `P:crates/winmac-gpu/src/metal/texture.rs:1681-1686`); bias mentah `P:crates/winmac-gpu/src/pipeline/metal.rs:252`, `P:tools/macos/metal-bridge.sh:7973`; pengakuan kode `P:crates/winmac-gpu/src/native_metal.rs:936-939`; census `:2109-2111` | D3D12 UNORM24: `bias × 2⁻²⁴`; float: `bias × 2^(e−23)`. Pada z < 0,5 offset Metal lebih kecil → acne/shimmer bila shadow map D24 | B6, B18 |
| K21 | (baru) RT dibuat ulang tanpa isi di bawah `RT_COMPRESS` | **BENAR** (kode) / dampak `HIPOTESIS` | Default on `play-main-mac.sh:188`; remake `P:crates/winmac-gpu/src/metal/texture.rs:1874-1886, 2362-2380` | Kandidat flash hitam/sampah sekali jalan pada RTT alias | B2, B19 |

Pipeline depth Metal (B6):

| aspek | status | bukti | dampak B6 |
|---|---|---|---|
| Depth comparison | Peta benar (D3D12 1..8 → `MTLCompareFunction` 0..7, lainnya Always) | `P:crates/winmac-gpu/src/pipeline/metal.rs:176-181, 234`; `P:tools/macos/metal-bridge.sh:5084`; sampler PCF `P:crates/winmac-gpu/src/descriptor/metal.rs:4054, 4083` | Tidak ada cacat |
| Reverse-Z | Diteruskan apa adanya; MetalFX diberi `depthReversed` dari flag title | `pipeline/metal.rs:234`; `metal-bridge.sh:7489` | Aman dengan D32F; masalah hanya lewat bias D24 |
| Depth bias | Mentah (bias, slope, clamp) | `pipeline/metal.rs:252`; `metal-bridge.sh:7973` | Benar untuk D32/D16; bergeser untuk D24→D32FS8; satuan bias Apple vs D3D12 `TIDAK TERVERIFIKASI` |
| Depth clip | `DepthClipEnable=false` → `MTLDepthClipModeClamp` | `pipeline/metal.rs:253`; `metal-bridge.sh:7974` | Sesuai semantik D3D12 |
| Depth bounds | Diabaikan | K17 | Kandidat bocor + biaya fragment (`HIPOTESIS`) |
| Shadow ray lokal | Dilewati default | K19 | Kandidat utama "shadow lokal hilang" |
| Border sampler shadow | (1,0,0,0)/(1,1,1,1) → opaque white | `P:crates/winmac-gpu/src/descriptor/metal.rs:4066-4075` | Tidak ada cacat |

Evaluasi hipotesis mitigasi `context.md` §5.3 terhadap kode:

1. Guard RTT non-depth ≤1024 di cabang `lazy_targets_enabled()`: tidak berpengaruh pada default karena `LAZY_TARGETS` mati (K7). Viewfinder seukuran render Balanced (1120 px) lolos guard. Kriteria `is_target_desc` juga mencakup UAV. Langkah termurah: biarkan `LAZY_TARGETS=0`.
2. Clear awal lewat `UNZERO_RT`: salah alamat (K10). Bila clear awal dibutuhkan, tempatnya di pembuatan `MTLTexture` (`P:crates/winmac-gpu/src/metal/texture.rs:2026`) atau remake `RT_COMPRESS` (K21). Clear bisa menutupi bug title yang membaca sebelum menulis.
3. `ALPHA_LIGHT=0.25`: didukung kode (`alpha_light.rs:17-20`, op scale `list/metal.rs:1582`). Efek samping: 25 % cahaya langit palsu kembali ke kabut/kaca interior. Manfaat untuk layar HP `TIDAK TERVERIFIKASI`. Dengan `RAYS=1` launcher membuang override ini (`P:tools/macos/launcher/Launch.swift:121`).
4. `EVICT_HEAP_UAV=0`: aman tetapi tanpa efek di Metal (K9).
5. Sync (port `barriers.rs`/`#1048`): `NARROW_BARRIERS` praktis tidak menyentuh barrier title (K11); perluasannya tidak berguna sebelum `WINMAC_METAL_BARRIER_GROUPS` (default mati, `list/metal.rs:2538-2541`). Celah yang lebih konkret: resolve MSAA dibuang, copy dibuang, remake `RT_COMPRESS`. Cek log: `"metal: a multisample resolve was dropped"`, `"metal: a texture copy was dropped"`, `"made again with shader write"`.
6. Tes A/B `C:220-236`: empat variabel yang dimatikan sudah mati atau no-op. Yang benar-benar berubah: `ALPHA_LIGHT 0→0.25`, `AMBIENT_FLOOR 0.1→0.2`, governor, densitas, dan FG. Untuk mengisolasi B6 tambahkan varian `WINMAC_RAY_SKIP=activate` dan `WINMAC_METAL_RT_COMPRESS=0`.

### 5.5 Evaluasi 18 teknik khusus Apple M5

Kolom counter memakai nama Instruments Metal System Trace / GPU Counters (Xcode 26; nama bisa berbeda antarversi). **Catatan observability:** `xctrace` tidak ada di mesin ini (`L:preflight.log`), jadi seluruh counter di bawah baru bisa diambil setelah Xcode penuh terpasang. Semua estimasi manfaat `HIPOTESIS`.

| no | teknik M5 | file target (path:baris @`6feb802`) | status | estimasi manfaat (`HIPOTESIS`) | risiko ke stabilitas/visual/Metal | counter Instruments Metal System Trace | ID bug |
|---|---|---|---|---|---|---|---|
| 1 | Format sempit (pixel/buffer narrowing) | Peta DXGI→MTL `P:crates/winmac-gpu/src/metal/format.rs:85-160` (DXGI 5..8 / 96-bit tanpa format Metal, komentar `:89`, jatuh ke `INVALID` `:159`; `:90` DXGI 9/10 → `RGBA16_FLOAT`); depth `P:crates/winmac-gpu/src/metal/texture.rs:1681-1688`; RGB9E5→`R32_UINT` `texture.rs:1733`, `P:tools/macos/metal-bridge.sh:7354-7356` | **bisa** (belum ada narrowing; RGB9E5↔R32Uint 32→32 bit demi `ShaderWrite`; 96-bit tidak didukung) | −5–15 % bandwidth RT HDR RGBA16F→RG11B10 | Kehilangan alpha/presisi, banding, shader yang membaca alpha salah; cache shader ikut | Bytes Read/Written From Main Memory, Texture Write Limiter, Fragment Occupancy | B7 |
| 2 | Memoryless tile targets | Tidak ada (`Memoryless` 0 hit). Kandidat `P:crates/winmac-gpu/src/metal/texture.rs:2026` + load/store action di bridge | **tidak** | Hemat memori & bandwidth depth/MSAA sementara | Tinggi: D3D12 tidak menandai target sementara; target yang dibaca pass lain rusak | Bytes Written To Main Memory, Metal Resource Allocations, GPU Last Level Cache Limiter | B7 |
| 3 | Kompresi tekstur BC / ASTC | BC native `P:crates/winmac-gpu/src/metal/format.rs:60-73, 138-155, 214-242`; cast BC ke sRGB `P:crates/winmac-gpu/src/mac_switches.rs:1119-1132`, `play-main-mac.sh:70`; ASTC 0 hit; `L:device.log` `supportsBC=1` | **ada** (BC) / **tidak** (ASTC) | BC sudah dipakai; transcode ke ASTC ≈0 bandwidth tambahan, biaya CPU Rosetta besar | ASTC menambah transcode CPU, hitch streaming, kualitas berubah. Tidak disarankan | Texture Cache Miss Rate, Texture Sample Limiter, Bytes Read From Main Memory | B7, B9 |
| 4 | Lossless resolve/copy | `P:crates/winmac-gpu/src/metal/texture.rs:2000-2020, 2362-2380` (`RT_COMPRESS`, default on `play-main-mac.sh:188`); resolve MSAA dibuang `P:crates/winmac-gpu/src/list/metal.rs:3498-3505` | **ada** (kompresi RT) / **tidak** (resolve) | −5–10 % bandwidth RT (sudah aktif) | Remake RT tanpa isi (K21); resolve dibuang bisa memberi gambar kosong bila title pakai MSAA | Compression Ratio of Texture Memory Read/Written, Bytes Written To Main Memory | B2, B14, B19 |
| 5 | MetalFX temporal sharpening | `P:tools/macos/metal-bridge.sh:7313, 7325-7353` (`WINMAC_METALFX_SHARPNESS`, 0–1); shader finish `:5421-5460`; default temporal `play-main-mac.sh:192` | **ada** | Biaya <0,3 ms di 1080p | Oversharpen memperkuat ghosting/shimmer | GPU Track: durasi encoder compute finish, ALU Limiter | B3, B8 |
| 6 | Mip bias | `P:crates/winmac-gpu/src/mip_bias.rs:1-11, 123-151, 169-176`; metadata entri MSC `P:crates/winmac-gpu/src/descriptor/metal.rs:3961-3973`, dipanggil `:2266-2279` | **ada** (opt-in, default mati) | Tekstur lebih tajam di 58 %, biaya tekstur +2–5 % | Shimmer vegetasi jauh (`auto-soft` lebih aman); sampler statis root tidak tersentuh (`mip_bias.rs:10-11`) | Texture Sample Limiter, Texture Cache Miss Rate | B8 |
| 7 | AF16 guest sampler | `P:crates/winmac-gpu/src/descriptor/metal.rs:4049-4090` (anisotropy title, clamp 1..16 `:4084`); `P:crates/winmac-metal-host/src/sampler.rs:94-98, 221-223` | **ada** (meneruskan) / paksa AF16 **bisa** | Paksa AF16 menaikkan biaya tekstur 3–8 % di permukaan miring | Bandwidth 153 GB/s; jangan untuk sampler pembanding/point | Texture Filtering Limiter, Texture Sample Limiter | B7 |
| 8 | GPU culling / ICB | ICB 0 hit. Culling title (meshlet `4fb41636`, HiZ) `play-main-mac.sh:136-142`; `ExecuteIndirect` `P:crates/winmac-gpu/src/list/metal.rs:3071`; occlusion konstan `:3798-3812` | **ada** (culling title) / **tidak** (ICB) | ICB untuk ExecuteIndirect: −1–3 ms CPU encode | ICB tidak memuat semua state D3D12 (root table/argument buffer MSC). Risiko tinggi | CPU: Metal Encoder time; GPU: Vertex Occupancy, Primitives Culled | B7, B9, B16 |
| 9 | Mesh animation LOD | Tidak ada di GPU. Proksi `WINMAC_DRAW_SCALE` `P:crates/winmac-hle/src/population.rs:12, 27, 189-191` | **tidak** (LOD animasi) / proksi **ada** | CPU guest turun lewat kepadatan, bukan LOD animasi | Butuh patch logika title; risiko pop-in | Time Profiler (CPU guest), Vertex Occupancy | B7, B9 |
| 10 | Instancing | Step function per instance `P:crates/winmac-gpu/src/pipeline/metal.rs:99-107`; draw instanced `P:crates/winmac-gpu/src/list/metal.rs:1943, 1970` | **ada** (meneruskan) | ≈0 (title sudah instancing) | Mengubah step/jumlah instance menyimpang dari draw title | Vertex Occupancy, draw calls per encoder | B7 |
| 11 | Mesh shader (Metal mesh + MSC) | Pipeline mesh `P:tools/macos/metal-bridge.sh:4982-5039`; draw indirect `:7151-7165`; `P:crates/winmac-gpu/src/list/metal.rs:2004-2020`; fix (n,0,0) `play-main-mac.sh:163` | **ada** | — (jalur wajib title) | Deadlock/indirect basi (`DRAIN_BEFORE`), validasi MSC | Mesh/Object Occupancy, GPU Track encoder render | B9 |
| 12 | Vertex fetch skinning | Tidak ada kode skinning khusus. Vertex fetch (`git show 6feb802:path`): `crates/winmac-gpu/src/pipeline/metal.rs:16-18, 76-78, 385-388`, `crates/winmac-gpu/src/metal/format.rs:163-167`. `git grep -i skin` hanya komentar (`emit/mask_flag_tests.rs:2`, `structure.rs:2198`; `list/metal.rs:3092` kata skin pada tekstur) | **`TIDAK TERVERIFIKASI`** | `TIDAK TERVERIFIKASI` (skinning milik shader title) | Mengubah shader title berisiko artefak animasi | Vertex Occupancy, Buffer Load Limiter | B7 |
| 13 | PSO precompile / cache async | Worker + budget `P:crates/winmac-gpu/src/pipeline/make.rs:1-22, 107-128, 358-360`; `MTLBinaryArchive` `P:tools/macos/metal-bridge.sh:96-150, 4808, 4963` (`FailOnBinaryArchiveMiss`) | **ada** | Hitch kompilasi turun di run kedua; run pertama tetap | Draw dibuang bila melewati budget (`make.rs:11-13, 20-22`) → objek hilang sesaat | Shader Compilation track, Pipeline State creation, Display: missed frames | B9, B10 |
| 14 | Function constants | `P:tools/macos/metal-bridge.sh:4667-4671` (hanya `tessellationEnabled`, `vertex_shader_output_size_fc` MSC); `P:crates/winmac-metal-host/src/render.rs:37-42` | **ada** (minimal) / spesialisasi **bisa** | −2–5 % ALU bila cabang konstan dispesialisasi | Ledakan varian PSO, hitch #13 naik | ALU Limiter, Shader Compilation count | B7, B9 |
| 15 | Argument buffers / `IRRootSignature` (+ promoted bindings `vodka`) | `P:crates/winmac-metal-host/src/msc.rs:21, 254-256`; entri tabel `{gpuVA, textureViewID, metadata}` `P:crates/winmac-gpu/src/descriptor/metal.rs:3, 44-47` | **ada** (argument buffer MSC) / promoted **bisa** | −5–10 % waktu GPU di 4 compute promoted (angka PC 13–15 % tidak bisa dipindah) | Perubahan ABI Rust↔bridge, cache shader dikunci ulang, rebuild bridge wajib | Buffer Load Limiter, Compute Occupancy, GPU Last Level Cache Limiter | B7 |
| 16 | ~4.200 program & `WINMAC_SPILL_SHADERS` | `P:README.md:198`, `P:docs/tuning.md:127`; spill `P:crates/winmac-gpu/src/pipeline.rs:140-170`; set `P:tools/macos/sets/16gb.txt:21` | **ada** | Hemat ≈700 MB RAM (angka mesin 8 GB `pipeline.rs:142-145`, bukan ukuran M5) | I/O disk saat translasi, hitch run pertama | Allocations/VM Tracker, File Activity, Shader Compilation | B7, B10 |
| 17 | DRS pacing | DRS title; MetalFX `inputContentProperties` saat `dyn_res` `P:tools/macos/metal-bridge.sh:7375, 7406-7412`; log `P:crates/winmac-gpu/src/render_size.rs:1-9`; pacing FG `metal-bridge.sh:3629-3641`; `WINMAC_RENDER_SCALE` `P:crates/winmac-gpu/src/mip_bias.rs:67` | **ada** (meneruskan DRS title) / pengendali host **tidak** | Pengendali DRS host bisa memangkas frame >50 ms 20–40 % | Osilasi resolusi, ghosting MetalFX saat skala melompat, interaksi mip bias `auto` | Display: frame interval & missed vsync, GPU Time per frame, drawable wait | B4, B5, B8 |
| 18 | Metal 4 tensor / ML denoise | `MTLTensor`/denoiser 0 hit. Jejak Metal 4 tunggal: `newMTL4CommandQueue` untuk instrumen spy `P:crates/winmac-metal-host/src/mac.rs:79-84`; `supportsMetal4FX` hanya untuk interpolator FG `P:tools/macos/metal-bridge.sh:1740-1742`. `L:device.log` `supportsMetal4FX=1` | **tidak** + **BLOCKED** | Tidak ada estimasi. Teknik ini tidak disetujui | (a) Tidak ada kode tensor/denoiser di repo. (b) RT default mati dan shadow ray dilewati (K19), jadi tidak ada sinyal RT bernoise untuk didenoise. (c) Deskriptor upscaler title hanya color/depth/motion/exposure/reactive (`list/metal.rs:2208-2223`), tanpa normal/roughness/albedo. Kapabilitas perangkat tidak membuktikan kompatibilitas | — | — |

### 5.6 Probe runtime Objective-C riil (`L:device.log`)

Isi persis berkas (2 baris, READ-ONLY):

| field | nilai | makna |
|---|---|---|
| `MTLCreateSystemDefaultDevice` → `device` | `Apple M5` | Perangkat Metal default |
| `physical_bytes` | `17179869184` (16,00 GiB) | RAM fisik |
| `recommendedMaxWorkingSetSize` | `12713115648` (11,84 GiB) | Saran driver untuk working set GPU |
| `supportsBCTextureCompression` → `supportsBC` | `1` | BC native tersedia |
| `MTLFXTemporalScalerDescriptor` → `supportsMetalFXTemporal` | `1` | MetalFX temporal scaler tersedia |
| `MTLFXFrameInterpolatorDescriptor` → `supportsFrameInterpolation` | `1` | `MTLFXFrameInterpolator` tersedia |
| `supportsMetal4FX` | `1` | Jalur MetalFX Metal 4 didukung perangkat + OS |
| `NSScreen` → `screen` | `Built-in Retina Display` | — |
| `maximumFramesPerSecond` → `maximumFPS` | `120` | ProMotion maksimum |
| `minimumRefreshInterval` → `minInterval` | `0.008333` s (≈120 Hz) | — |
| `maximumRefreshInterval` → `maxInterval` | `0.041667` s (≈24 Hz) | — |

**Penegasan:** probe ini adalah pembacaan kapabilitas perangkat dan layar saat diam. Probe ini **bukan pengukuran FPS aktual** dan `recommendedMaxWorkingSetSize` **bukan batas alokasi keras** macOS. `supportsMetal4FX=1` juga bukan bukti bahwa kode memakai tensor atau denoiser ML. Refresh aktual selama gameplay `BELUM TERUKUR`.

---

## 6. Protokol Baseline & Kumpulan Log Mentah (Task 9)

### 6.1 Status

- Baseline **gameplay**: **`BELUM TERUKUR`** untuk seluruh 30 skenario. Executable game belum ada, jadi tidak satu pun perintah §6.5 pernah dieksekusi.
- Catatan akurasi T9-verif: field `hitches`, `worst_ms`, `gpu_errors` berada di **`P:crates/winmac-gpu/src/metal/mod.rs:826-832`** (`6feb802`; `gpu_errors` `:826`, `worst_ms` `:828`, `hitches` `:829`, pesan `"metal frame summary"` `:832`), bukan `:832-870`. Bridge **`target/metal`** sekarang **sudah tersedia** (`x86_64-unix`, `x86_64-windows`) setelah uji non-game kepala; yang belum ada adalah executable game dan baseline gameplay.

### 6.2 Temuan instrumentasi

1. `P:tools/macos/play-logged.sh:14` memaksa `WINMAC_METAL_HITCH_MS=100` bila tidak diset. Kirim `WINMAC_METAL_HITCH_MS=50` sebagai argumen. Default bridge tanpa env = 50 (`P:crates/winmac-gpu/src/metal/mod.rs:564-575`).
2. `P:tools/macos/score-bench.sh:7` hanya membaca `fps`, `frame_ms`, `gpu_ms` dari baris `metal frame summary`. `hitches`, `worst_ms`, `gpu_errors` ada di log tetapi tidak di-parse skrip mana pun.
3. `render_mode` terkunci hash exe `b99f876b…4239e93` (`P:apps/winmac/src/hooks.rs:~399`). Exe lain: log "render scale override unavailable for this title build" dan resolusi internal bukan 1120×624.
4. Tidak ada instrumen latency input→present maupun present→present. `WINMAC_FG_MAX_LATENCY_MS` hanya pembatas.
5. GPU p99 dan 1 % low per frame tidak tersedia; log hanya rata-rata jendela 5 s (`REPORT = 5 s`, `P:crates/winmac-gpu/src/metal/mod.rs:577-578`).
6. `xctrace` dan CLI `metal-shaderconverter` tidak ada (`L:preflight.log`), jadi p99/1 % low via Instruments belum mungkin tanpa Xcode penuh.

Skrip yang diaudit:

- `P:tools/macos/play-logged.sh` (21 baris): `<tag> [WINMAC_X=value ...]`, tiap `KEY=val` di-export (`:9-10`); exe dari `WINMAC_GAME_EXE` (kosong → exit 2, `:12-13`); log `bench-logs/<tag>.log` ditimpa bila tag sama (`:15-21`); `RAYS=1` → `play-rays.sh`, selain itu `repro-native.sh` (`:19-20`). Tidak mencatat waktu mulai adegan, env final, `git rev`, atau hash exe.
- `P:tools/macos/score-bench.sh` (19 baris, identik di `W:`): `n, min, p5, p10, med, mean`, % jendela ≥20/25/30 fps (`:16`); `DETAIL=1` per jendela (`:17`). Statistik atas jendela 5 s, `mean` tidak frame-weighted, persentil `int(n*p)+1`. Seluruh log ikut dihitung termasuk boot/loading/Enter otomatis detik 20/30/40 (`play-main-mac.sh:94`).
- `P:tools/macos/score-window.py` (60 baris): `<start_s> <end_s> <log...>`, detik relatif ke timestamp pertama log (`:25-29`); parse `frame`, `gpu_ms`, `gpu_errors` (`:31`); keluaran fps = Δframe/Δwaktu, GPU ms/frame frame-weighted, galat GPU kumulatif (`:43-44`); butuh ≥2 ringkasan.
- `P:tools/macos/score-compute.py` (121 baris): peringkat pipeline compute; butuh `WINMAC_METAL_GPU_TIMES=2 WINMAC_METAL_GPU_TIMES_ROWS=600 WINMAC_PROGRAM_NAMES=1`; menyalakan GPU_TIMES mengubah perilaku encoder (`P:tools/macos/metal-bridge.sh:7194`), jadi bukan alat baseline.
- `P:tools/macos/memwatch.sh` (33 baris, identik di `W:`): sampel tiap 10 s ke CSV kolom `time,winmac_gib,wine_gib,mtlcompiler_gib,gpu_in_use_gib,wired_gib,compressed_gib,free_gib,swap_used_gib,pressure` (`:21-32`); pressure 1/2/4 dari `kern.memorystatus_vm_pressure_level`; swap dari `vm.swapusage`; GPU dari ioreg.

| metrik | tercatat otomatis? | sumber | keterbatasan / cara realistis |
|---|---|---|---|
| fps per jendela 5 s | Ya | `fps=` (`P:crates/winmac-gpu/src/metal/mod.rs`, blok `:826-832`) | Rata-rata jendela; apakah frame sintetis FG ikut dihitung belum diverifikasi; log `mvfg … real X ms` (`P:tools/macos/metal-bridge.sh:3758`) memberi frame nyata |
| GPU avg | Ya | `gpu_ms=`; `score-window.py` frame-weighted | OK |
| GPU p99 | Tidak | — | Capture Metal (`WINMAC_METAL_CAPTURE_AT=<frame>`, `metal-bridge.sh:2238`) atau Instruments (butuh Xcode) |
| 1 % low | Tidak | — | `xctrace` Game Performance / Metal System Trace (butuh Xcode) atau video 120 fps; `p5/min` jendela bukan 1 % low |
| hitch ≥50 ms | Ya, per jendela | `hitches=`, `worst_ms=` (`mod.rs:828-829`) | Tidak di-parse skrip; ambang = `WINMAC_METAL_HITCH_MS` |
| peak `currentAllocatedSize` | Sebagian | `memory at periodic: device X GiB allocated` tiap ~5 s (`metal-bridge.sh:8701-8703, 429`) | Peak = maks sampel 5 s |
| `vm.swapusage` | Ya | `host telemetry: swap X MiB` (`metal-bridge.sh:446`); `memwatch` | `memwatch` sumber utama |
| `memory_pressure` | Ya | `host telemetry: pressure` (`:437-446`); `memwatch` | Catat level maks dan sumbernya |
| resolusi render/output | Ya | `host telemetry … render WxH, output WxH, drawable WxH, upscaler, fg, set` | Verifikasi preset tiap run |
| latency input→present | Tidak | — | Kamera 120/240 fps, ≥20 sampel per kondisi, median + p95 |
| latency present→present | Tidak | — | Video 120 fps (frame unik vs duplikat) atau Instruments |
| GPU fault / error | Ya | `gpu_errors=` (`mod.rs:826`), `score-window.py:44` | Untuk B11 |

Run pertama pada cache dingin tidak boleh dipakai (`P:tools/macos/play-main-mac.sh:168-169`). Lakukan 1 peluncuran pemanasan terbuang per kombinasi mode FG.

### 6.3 Konfigurasi terkunci & aturan pengambilan

| parameter | nilai | pengunci |
|---|---|---|
| Preset | `WINMAC_SET=16gb` | `P:tools/macos/winmac.sh:64-72` |
| Konsol | Series S (default; `WINMAC_CONSOLE` tidak diset) | `P:tools/macos/repro-native.sh:26` |
| Output | 1920×1080 | `P:README.md:136` |
| Upscaler | `WINMAC_UPSCALER_MODE=balanced` (58 % → 1120×624) + `FIDELITYFX_METALFX=temporal` | `P:apps/winmac/src/hooks.rs:355-365` |
| RT | `RAYS=0` | `P:tools/macos/play-main-mac.sh:28-34` |
| Hitch | `WINMAC_METAL_HITCH_MS=50` | §6.2 |
| Densitas/jarak | **Keputusan terbuka.** Perintah memakai default launcher (crowd 0.5, traffic 0.5, draw 0.7) dan menyematkannya eksplisit | `P:tools/macos/play-main-mac.sh:91-92` |
| FG off | `WINMAC_METALFX_FG=0`, `WINMAC_FG_MODE` tidak diset | `P:tools/macos/metal-bridge.sh:1746-1747, 81-90` |
| FG mvfg3x | `WINMAC_FG_MODE=mvfg3x`, `WINMAC_LOW_LATENCY` tidak diset | `metal-bridge.sh:81-90` |

Verifikasi 1120×624: `render_percent("balanced") = 58` (`hooks.rs:355-360`), rumus sisi `((out*pct+800)/1600)*16` (`:363-365`): 1920 → (111360+800)/1600 = 70 → 1120; 1080 → (62640+800)/1600 = 39 → 624. Tes unit `balanced_render_dimensions` (`:413-418`) dan `render_percent_is_bounded_and_grid_aligned` (`:420-429`) mengunci nilai ini tetapi belum dijalankan untuk run gameplay. Batas Series S `1707*960 = 1.638.720` px (`P:crates/winmac-game/src/hooks.rs:189`) hanya berlaku di jalur `WINMAC_RENDER_SCALE`. Jebakan: `WINMAC_RENDER_SCALE` yang diset mengambil alih (`P:apps/winmac/src/run.rs:494-495`).

Aturan: (1) satu peluncuran = satu tag unik; (2) masuk adegan, tunggu stabil ≥30 s, ukur ≥90 s, catat detik S/E dari awal log; (3) urutan interleaved `off, mvfg3x, off, mvfg3x, off, mvfg3x`, jeda ≥25 s dan `wineserver -k` antar run (derau ±1,5 fps, `P:tools/macos/bench-native.sh:8-9`); (4) GPU kosong sebelum run (<3 GB "In use system memory", `bench-native.sh:14-15`); (5) `memwatch.sh` di terminal kedua, CSV bernama sama dengan tag; (6) status `SELESAI` hanya bila log mentah ada dan verifikasi V lulus.

Definisi adegan (usulan, perlu persetujuan): `kota` (titik/rute tetap kota siang), `interior` (ruangan tetap), `HP` (ponsel terbuka), `kamera HP` (aplikasi kamera ponsel terbuka), `berkendara` (rute mobil tetap). Titik/rute disimpan sekali dan dipakai ulang.

### 6.4 Matriks baseline 30 skenario (semua `BELUM TERUKUR`)

Kolom "preset & resolusi" = nilai target terkunci, bukan hasil ukur.

| tag_run | adegan | mode_fg | run | preset & resolusi | GPU avg (ms) | GPU p99 (ms) | native FPS | 1% low | hitch >=50ms | peak currentAllocatedSize | vm.swapusage | memory_pressure | latency input-present | latency present-present | status |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| base-kota-off-r1 | kota | off | 1 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-kota-off-r2 | kota | off | 2 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-kota-off-r3 | kota | off | 3 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-kota-mvfg3x-r1 | kota | mvfg3x | 1 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-kota-mvfg3x-r2 | kota | mvfg3x | 2 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-kota-mvfg3x-r3 | kota | mvfg3x | 3 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-interior-off-r1 | interior | off | 1 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-interior-off-r2 | interior | off | 2 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-interior-off-r3 | interior | off | 3 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-interior-mvfg3x-r1 | interior | mvfg3x | 1 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-interior-mvfg3x-r2 | interior | mvfg3x | 2 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-interior-mvfg3x-r3 | interior | mvfg3x | 3 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-hp-off-r1 | HP | off | 1 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-hp-off-r2 | HP | off | 2 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-hp-off-r3 | HP | off | 3 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-hp-mvfg3x-r1 | HP | mvfg3x | 1 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-hp-mvfg3x-r2 | HP | mvfg3x | 2 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-hp-mvfg3x-r3 | HP | mvfg3x | 3 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-kamerahp-off-r1 | kamera HP | off | 1 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-kamerahp-off-r2 | kamera HP | off | 2 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-kamerahp-off-r3 | kamera HP | off | 3 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-kamerahp-mvfg3x-r1 | kamera HP | mvfg3x | 1 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-kamerahp-mvfg3x-r2 | kamera HP | mvfg3x | 2 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-kamerahp-mvfg3x-r3 | kamera HP | mvfg3x | 3 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-berkendara-off-r1 | berkendara | off | 1 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-berkendara-off-r2 | berkendara | off | 2 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-berkendara-off-r3 | berkendara | off | 3 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-berkendara-mvfg3x-r1 | berkendara | mvfg3x | 1 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-berkendara-mvfg3x-r2 | berkendara | mvfg3x | 2 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |
| base-berkendara-mvfg3x-r3 | berkendara | mvfg3x | 3 | 16gb, Series S, 1080p Balanced 58%, 1120x624 (target; belum diverifikasi) | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR | BELUM TERUKUR |

Baris tabel: 30 (5 adegan × 2 mode × 3 run). Tiap tag menghasilkan `bench-logs/<tag>.log` dan `bench-logs/<tag>.memwatch.csv` (`bench-logs/` dibuat oleh `play-logged.sh:15`, git-ignored).

### 6.5 Perintah siap pakai untuk user (belum dieksekusi; exe belum ada)

Jalankan dari root checkout `polarized`. Ganti `GAME` dengan path exe sebenarnya.

```sh
cd /Users/mhariririzkihabibi/Desktop/myownbuild/polarized
export GAME='/ISI/PATH/exe-game.exe'
unset WINMAC_FG_MODE WINMAC_RENDER_SCALE WINMAC_LOW_LATENCY WINMAC_CONSOLE
```

Satu run (terminal A = game, terminal B = memwatch). Pola `<TAG>` = `base-<adegan>-<fg>-r<n>`:

```sh
# Terminal B (mulai sebelum game, Ctrl-C sesudah game ditutup):
tools/macos/memwatch.sh bench-logs/<TAG>.memwatch.csv

# Terminal A, FG off:
WINMAC_GAME_EXE="$GAME" WINMAC_SET=16gb tools/macos/play-logged.sh <TAG> \
  RAYS=0 WINMAC_UPSCALER_MODE=balanced WINMAC_METAL_HITCH_MS=50 \
  WINMAC_CROWD_DENSITY=0.5 WINMAC_TRAFFIC_DENSITY=0.5 WINMAC_DRAW_SCALE=0.7 \
  WINMAC_METALFX_FG=0

# Terminal A, FG mvfg3x:
WINMAC_GAME_EXE="$GAME" WINMAC_SET=16gb tools/macos/play-logged.sh <TAG> \
  RAYS=0 WINMAC_UPSCALER_MODE=balanced WINMAC_METAL_HITCH_MS=50 \
  WINMAC_CROWD_DENSITY=0.5 WINMAC_TRAFFIC_DENSITY=0.5 WINMAC_DRAW_SCALE=0.7 \
  WINMAC_FG_MODE=mvfg3x
```

Verifikasi V tiap log (baca saja):

```sh
L=bench-logs/<TAG>.log
grep -c 'using 58% render scale' "$L"
sed 's/\x1b\[[0-9;]*m//g' "$L" | grep 'host telemetry' | tail -1
```

Hasil pertama harus ≥1; baris kedua harus memuat `render 1120x624`, `output 1920x1080`, mode FG yang dimaksud, dan `set 16gb`.

Skor (sesudah user mencatat detik S..E):

```sh
tools/macos/score-window.py S E bench-logs/<TAG>.log
DETAIL=1 tools/macos/score-bench.sh bench-logs/<TAG>.log
sed 's/\x1b\[[0-9;]*m//g' bench-logs/<TAG>.log | grep 'metal frame summary' | sed -n 's/.* hitches=\([0-9]*\).*/\1/p'
sed 's/\x1b\[[0-9;]*m//g' bench-logs/<TAG>.log | grep 'memory at periodic' | sed -n 's/.*device \([0-9.]*\) GiB allocated.*/\1/p' | sort -n | tail -1
```

Regex `sed`/`grep` belum diuji pada log nyata; cocokkan dengan satu baris nyata dulu. Kirim ke kepala: semua `bench-logs/base-*.log`, `*.memwatch.csv`, catatan detik S/E per tag, dan keluaran perintah V.

### 6.6 Lampiran: baseline non-game di M5 (HEAD `6feb802`, sumber `L:`)

**Pemisahan tegas:** semua angka di lampiran ini berasal dari tes unit, uji konversi shader, fixture compute GPU, dan benchmark sintetik. Tidak satu pun adalah angka gameplay. Baseline gameplay tetap `BELUM TERUKUR` (§6.4). Seluruh angka di bawah dihitung ulang oleh sintesis ini langsung dari log (`grep "test result"` dijumlahkan per berkas).

Kontrol: Apple M5 10 GPU, 17.179.869.184 byte RAM, macOS 27.2.1 (`26B131`), `cargo 1.98.1`, commit uji `6feb8023ecaa5313922c4a32e65d34a1e31fcb49` (`L:preflight.log`, `L:bench/before.commit`); CrossOver Wine hasil build skrip repo (`wine-11.0`); target `x86_64-pc-windows-gnullvm`. `vm.swapusage` saat preflight: total 2048.00M, used 752.50M, free 1295.50M; memori bebas sistem 71 %.

| pemeriksaan | log | hasil terverifikasi | catatan |
|---|---|---|---|
| Shader, core, game di host (`cargo test -p winmac-shader -p winmac-core -p winmac-game`) | `L:host-before.log` | **440 lulus, 0 gagal, 12 diabaikan** | Termasuk blok 395 lulus / 11 diabaikan untuk `winmac-shader` |
| winmac, loader, game via Wine (`tools/macos/test-wine.sh -p winmac -p winmac-loader -p winmac-game`) | `L:wine-before.log` | **165 lulus, 0 gagal, 3 diabaikan** | Log memuat satu peringatan `rundll32.exe c0000135` saat start Wine; tidak menggagalkan tes |
| `alias::tests::` dengan hanya direktori `external` GPTK 4.0b3 disalin | `L:alias-wine-cx-1.log`, `-2.log`, `-3.log` | **9/11** di ketiga run (2 gagal: `aliased_gpu_writes_notify_overlapping_texture_tracker`, `aliased_shadow_refreshes_widened_rgb32_view`; pesan `alias_region failed`) | Prefix sama dengan pasangan di bawah |
| `alias::tests::` sesudah direktori `redist/wine` juga dipasang sesuai `setup.sh` | `L:alias-test-wine-gptk-1.log`, `-2.log`, `-3.log` | **11/11** di ketiga run | 3 pasangan A/B satu variabel; `L:alias-serial.log` (serial, setup lama) 9/11; `L:alias-gptk.log` 11/11 |
| Suite GPU dan format via Wine sebelum ditto `redist/wine` | `L:wine-gpu-before.log` | 1205 lulus, **2 gagal**, 46 diabaikan | Konsisten dengan dua tes alias di atas |
| Suite GPU dan format via Wine sesudah ditto `redist/wine` sesuai `setup.sh` | `L:wine-gpu-complete-before.log` | **1208 lulus, 0 gagal, 47 diabaikan** | **Tidak membuktikan apa pun tentang bug visual.** Tes alias bergantung host D3D12 lama (`alias.rs:602`, `host.rs:292`); backend game tetap Metal |
| Konversi MSC wajib tanpa `DYLD_LIBRARY_PATH` | `L:msc-before.log` | 1 lulus, **2 gagal** | Fallback path gagal menemukan library |
| Konversi MSC wajib `x86_64-apple-darwin` + `WINMAC_REQUIRE_MSC=1` + `DYLD_LIBRARY_PATH` ke `Resources` GPTK + Cargo dari `rustup which cargo` | `L:msc-before-retry.log` | **3/3 lulus** (`emit::msc_tests::writes_the_emitters_mesh_program_for_the_wine_test`, `the_converter_reflects_the_mesh_threads_the_emitter_wrote`, `the_converter_takes_the_typed_gap_programs`); 403 filtered | Target `target/x86_64-apple-darwin/debug` |
| `tools/metal/msc-smoke/run.sh` | `L:msc-smoke-before.log` | **Gagal** sesudah menulis DXIL (2992 byte): panic `metal-shaderconverter: Os { code: 2, kind: NotFound }` | CLI `metal-shaderconverter` tidak ada (`L:preflight.log`) |
| Probe API GPTK alternatif | `L:msc-probe.rs` + `L:probe-before.log` | `winmac_metal_host::msc` memuat `libmetalirconverter.dylib` dari GPTK 4.0b3 (`~/Library/Application Support/GPTKPatcher/Toolkits/4.0b3/external/D3DMetal.framework/Versions/A/Resources/`); layout 3 lokasi (`user_data` 0/16, `view_marks` 16/8, `view_writes` 24/8), threads `[64,1,1]`, top-level 32 byte, metallib 4888 byte | Memeriksa ukuran grup dan layout sebelum eksekusi |
| Fixture compute GPU jalur library (metallib dari probe) | `L:msc-lib-before.log` | `case 0` (offset tabel 0, SRV 1, UAV 2) dan `case 1` (offset 64, SRV 3, UAV 4): **0 dari 64 word salah**, 0 tulis di luar view; `MSC SMOKE PASS`; terhubung ke Apple M5 | Menguji fixture compute saja, belum seluruh shader pengganti |
| Fixture compute GPU jalur DXIL (konversi di host) | `L:msc-dxil-before.log` | Pipeline dari DXIL 2992 byte di sisi Mac (0,8 ms); `case 0` dan `case 1`: **0 dari 64 word salah**, 0 tulis di luar view; `MSC SMOKE PASS` | Waktu `case 0` 2.813.457 µs mencakup pembuatan pipeline pertama; bukan angka performa |
| Benchmark sintetik refresh tekstur di Wine (`cargo bench -p winmac-formats --bench tex_refresh`, `6feb802`) | `L:bench/before-1.log`, `-2.log`, `-3.log` | `whole_partial` BC7: 1194,6 / 1204,7 / 1191,2 µs → **median 1,1946 ms**; `whole_partial` RGBA8: 4752,8 / 4857,2 / 4747,8 µs → **median 4,7528 ms** | **Tes sintetik, bukan gameplay.** Fixture: satu halaman 64 KiB berubah dalam tekstur 4096² dengan 13 mip, 26 iterasi per run |
| Build launcher GUI (SDK default 27.2) | `L:gui-before.log` | **Gagal**: `SwiftUIMacros.StateMacro could not be found` di `SetupGuide.swift:43:24`, `:44:24`, `:45:24`, `:46:24`; turunan `:58:50` (`self is immutable`), `:109:13`, `:113:55` (`cannot find '$confirm'`) | Lihat `B13` |
| Build launcher GUI dengan `SDKROOT` `MacOSX26.5.sdk` | `L:gui-26-before.log` | **Sukses** ("Open WinMac.app next to setup.sh to play.") | Penandatanganan ad-hoc, `arm64` |

Pengukuran tambahan kepala di working tree `astra/phase-1` (`P:docs/astra-lab.md`, bukan `6feb802`): dua seri A/B bergantian, 6 pasangan per seri + 1 pemanasan per varian, membandingkan `6feb802` dengan salinan yang hanya memuat `sahib453/WinMac` `f69a873`. Median dari 12 median: `changed_runs` BC7 788,55 → 488,65 µs (−38,03 %), RGBA8 3.146,60 → 2.193,75 µs (−30,28 %); refresh seluruh mip BC7 −13,11 %, RGBA8 −13,18 %; refresh mip terdampak BC7 −29,08 %, RGBA8 −29,69 %; kontrol detile parsial bergerak dalam 0,10 µs. Ini juga tes sintetik. Selisih mikrodetik ini tidak boleh ditambahkan ke waktu frame game.

Kebersihan berkas sumber: semua log di `L:` hanya dibaca. Tidak ada berkas di `polarized`, `references/*`, maupun `phase-logs/` yang ditulis atau ditimpa oleh sintesis ini. Pengecekan baris `P:` memakai `git show 6feb802:<path>`.

---

## 7. Aspek Operasional Lingkungan & Migrasi (Task 2 + Task 4 + Task 7 + Task 9)

### 7.1 Preset `16gb` asli WinMac `v0.1.6`: integrasi & perbandingan dengan preset target M5

- Fakta: `16gb.txt` identik di `P:` dan `W:` (SHA-256 `352d18be…96cb`). Tidak ada yang perlu di-backport dari preset `v0.1.6`.
- Yang berbeda dan relevan ada di `play-main-mac.sh` `W:` (§4.10). Kandidat yang layak diuji sebagai switch, bukan default: `AUDIO_STEADY`, `AUDIO_PRIORITY`/`PROCESS_PRIORITY` (keduanya `TAHAN` sampai A/B audio `B31`), `METALFX_FG_PRESERVE`/`GUARD` (`B3`), `METAL_AMBIENT_DEPTH_CACHE` (`B1`/`B32`), `PACKET_WINDOW`, `BIND_REUSE`, `ONE_PAD`.
- Cara integrasi: preset target M5 (`tools/macos/sets/m5-16gb-seriess.txt`, dibuat di F4) **memuat ulang isi `16gb.txt` apa adanya** ditambah switch memori/governor yang tidak di-`d` oleh `play-main-mac.sh` (mis. `WINMAC_METAL_GOVERNOR`, `WINMAC_METAL_GOVERNOR_GB`, `WINMAC_METAL_PRESSURE_GOV`). Switch yang di-`d` oleh `play-main-mac.sh` (`ALPHA_LIGHT`, `AMBIENT_FLOOR`, densitas, `DRAW_SCALE`, `UPSCALER_MODE`) **tidak bisa** dioverride dari berkas set (§4.5); taruh di `tools/macos/play-m5.sh` sebagai `export` sebelum `exec tools/macos/repro-native.sh`.

### 7.2 GUI setup

- Struktur `P:tools/macos/launcher/` (`6feb802`): `App.swift` (324 baris; tab System/Session/Advanced/Support, `:21`), `Launch.swift` (210; opsi, `Settings`, `environment`, `process`), `Session.swift` (129; `UserDefaults` kunci `settings`, `:16,30`), `SetupGuide.swift` (136), `Style.swift`, `Icon.swift`, `Info.plist`. `W:` menambah `Bindings.swift`, `Controls.swift`, `Update.swift`, `update.sh`.
- `Build Launcher.command` (`P:`): baris 12 `swiftc -target arm64-apple-macosx15.0 -O "$src"/{Launch,Session,Style,SetupGuide,App}.swift`; lalu `swift Icon.swift`, `iconutil`, `Info.plist` (`LSMinimumSystemVersion 15.0`), `codesign --sign -` (ad-hoc, tidak dinotarisasi). **Koreksi akurasi T7:** pembuatan `Resources/switches.txt` (grep `WINMAC_[A-Z0-9_]+|WINEMSYNC` dari `tools/macos/{repro-native,play-main-mac,rays,rays-compute,winmac}.sh`, `tools/macos/sets/16gb.txt`, `docs/{tuning,macos}.md`, `winmac.example.toml`) berada di **baris 16–19**, bukan 21–24. Berkas Swift baru wajib ditambah manual ke daftar `swiftc`. `W:Build Launcher.command:12-20` mengompilasi 8 berkas Swift dan menyalin `update.sh`.
- `setup.sh`: cek macOS 15+ (`P:setup.sh:17-18`), Rosetta (`:19`), Xcode CLT (`:20`), Homebrew formula (`:21, 31`), ruang disk (`:24-26`), toolchain + target `gnullvm` (`:48-49`), symlink cache build (`:51-59`), Wine (`:61-75`), GPTK (`:82-116`), bridge Metal (`:147-149`). `W:setup.sh:151-156` menambah rebuild bridge FSR 4.
- `START HERE.txt`: identik di `P:` dan `W:`; menjelaskan Gatekeeper "Open Anyway", `xattr -dr com.apple.quarantine` bila ter-translocate, dan "No rays = highest fps".
- `winmac.example.toml`: path game di luar repo (`:3`), `cache_dir` (`:10-11`).
- Override GUI: tab Advanced menerima nama `^WINMAC_[A-Z0-9_]+$` atau `WINEMSYNC` (`P:tools/macos/launcher/Launch.swift:97-99, 145`; `App.swift:262-288`), menimpa pilihan reguler. Jadi `WINMAC_ALPHA_LIGHT=0.25`, `WINMAC_AMBIENT_FLOOR=0.3`, `WINMAC_FG_MODE` bisa diberikan tanpa mengubah Swift. Opsi reguler GUI tidak mencakup `ALPHA_LIGHT`, `AMBIENT_FLOOR`, `RAY_SKIP`, post-FX, `MIP_BIAS`, `FG_MODE`, `LOW_LATENCY`. Dengan `RAYS=1`, GUI membuang override `WINMAC_SHADER_REPLACE*`, `METAL_RT`, `RAY_SKIP`, `AMBIENT`, `ALPHA_LIGHT` (`Launch.swift:119-122, 147-149`, `env -u` `:158`). `WINMAC_KEYMAP` di `P:` hanya `pc|legacy` (`:60`).
- Risiko update: jangan salin `Update.swift`/`update.sh` dari `W:` tanpa mengganti sumber `sahib453/WinMac` (`W:tools/macos/launcher/Update.swift:28, 76`; `W:update.sh:37, 45`).

**Kegagalan build launcher saat ini (`B13`, `L:gui-before.log`):** `Build Launcher.command` gagal pada Swift **6.4.2** (CommandLineTools) + SDK **27.2**: `error: external macro implementation type 'SwiftUIMacros.StateMacro' could not be found for macro 'State()'; plugin for module 'SwiftUIMacros' not found` di `SetupGuide.swift:43:24`, `:44:24`, `:45:24`, `:46:24`, dengan galat turunan `:58:50`, `:109:13`, `:113:55`. Di SDK 27.2 `SwiftUI.State` dideklarasikan sebagai macro `#externalMacro(module: "SwiftUIMacros", type: "StateMacro")`, dan plugin `SwiftUIMacros` tidak ada di CommandLineTools Swift 6.4.2. Mitigasi yang sudah diverifikasi kepala pada salinan di luar repo: (a) `SDKROOT` = `MacOSX26.5.sdk` sukses (`L:gui-26-before.log`, ad-hoc signed, `arm64`); (b) `typealias LauncherState<Value> = SwiftUI.State<Value>` + atribut `@LauncherState` menggantikan `@State` sukses build penuh `arm64` di SDK 27.2. Tes Swift launcher yang hanya mengompilasi `Launch.swift` tidak mendeteksi masalah ini. Repo `6feb802` belum diubah, jadi `B13` tetap `OPEN`. Rencana perbaikan ada di §9 F4.

### 7.3 Manajemen cache

| cache | lokasi | mekanisme | batas ukuran | invalidasi |
|---|---|---|---|---|
| Translasi shader (`VSH2`/`VSL1`/`VSHE`) | `<cache_dir>/shaders/<16 hex hash translator>/` (`P:apps/winmac/src/run.rs:118`; `P:crates/winmac-gpu/src/shader_cache.rs:32-34`) | Kunci = hash sumber translator + `ENCODING` (`include_bytes!("shader_cache.rs")`, `:80`) + loop limit + wave32 + tanda switch (`:50-89`; `P:crates/winmac-gpu/src/mac_switches.rs:1951-1992`) | Tidak ditemukan batas eksplisit (`TIDAK TERVERIFIKASI`) | Otomatis saat translator/switch berubah (folder baru); hapus folder; `WINMAC_METAL_NO_CACHE=1` bypass |
| Pipeline library D3D12 (`VPL2`, checksum FNV-1a) + early list | `<cache_dir>/pipelines` (`P:apps/winmac/src/prebuild.rs:42`; `P:crates/winmac-gpu/src/pipeline/library.rs:55-60, 200-237`) | Tanda + checksum; blob rusak ditolak | Tidak ditemukan | Hapus folder |
| Metal IR + binary archive (`pipelines.metallib`) | `<WINMAC_METAL_CACHE atau WINMAC_CACHE_DIR>/metal-cache-v1-f<gpu_family>/{ir,pipelines.metallib}` (`P:tools/macos/metal-bridge.sh:111-130`) | `MTLBinaryArchive` dimuat; gagal → mulai ulang; simpan atomik tmp+rename (`:151-166`); flush saat SIGTERM (`:170`, `:9303`) | Tidak ditemukan | Ganti `gpu_family` → folder baru; hapus folder; `WINMAC_METAL_CACHE=<folder>` memindah (`P:docs/tuning.md:209`) |
| Cache D3DMetal (jalur non-native) | `$(getconf DARWIN_USER_CACHE_DIR)d3dm/<exe>/shaders.cache` (`P:docs/macos.md:196`) | Hash container | — | Hash nol tidak dipakai (`:198`) |
| Image title ter-map | `<cache_dir>/images/winmac-image-<hash>.dll` (`P:docs/macos.md:329`) | — | — | — |
| Temporal scaler MetalFX | `temporal-scaler.key` di samping shader cache | Hanya `W:` | — | Tidak ada di `P:` |
| VSH5 (`vodka`) | `LARP_CACHE_DIR` / `%LOCALAPPDATA%/larp/cache` | Digest BLAKE3 per entri | — | Referensi saja (§3.9) |
| `inflate_cache` (`vodka`) | RAM (bukan disk), 16 shard | LRU per shard | 192 MiB default di RAM 15–23 GiB; override `LARP_INFLATE_CACHE_MB` | Referensi; usulan `WINMAC_INFLATE_CACHE_MB` default 0 |

- `cache_dir` default `%LOCALAPPDATA%\winmac\cache` → di Wine `<prefix>/drive_c/users/crossover/AppData/Local/winmac/cache`; ubah lewat `WINMAC_CACHE_DIR` atau `winmac.toml` (`P:crates/winmac-core/src/config.rs:96-98, 138-146`). Path wajib di luar repo (`ensure_outside_repo`).
- Migrasi ke basis `v0.1.6`: `shader_cache.rs` berubah +30 baris antara `d08a11c` dan `781f76d`; kunci cache bergantung hash sumber, jadi cache lama kemungkinan tidak terpakai (`HIPOTESIS`). Dokumen menyebut translasi penuh "10 minutes or more at 1 to 15 fps" (`P:docs/tuning.md:209`). Setiap perubahan pada `shader_cache.rs` atau switch translasi di F1–F5 memicu cold rebuild; jadwalkan satu run pemanasan terbuang sesudahnya.
- `W:` menambah `WINMAC_PREWARM` (`auto|1|only|recent|0`) di `W:tools/macos/winmac.sh:124-153`; tidak ada di `P:`.
- Ukuran disk cache aktual di mesin ini: `BELUM TERUKUR` (cek dengan `du -sh` pada folder di atas sesudah run pertama).

### 7.4 Manajemen save

- Lokasi: `<data_dir>/<title id 8 hex>/saves` dan `settings.ini` di sebelahnya; kuota dari `MicrosoftGame.config` (`P:crates/winmac-hle/src/runtime.rs:108-118`; `P:apps/winmac/src/run.rs:389-403`). Default di Wine: `<prefix>/drive_c/users/crossover/AppData/Local/winmac/data/<title id>/`, prefix default `target/wineprefix-play` (`P:docs/tuning.md:215-221`). Terpisah dari cache.
- `xgamesave` (`P:crates/winmac-hle/src/modules/xgamesave.rs:1-20`): folder per user dan service config; update atomik (tulis `v<N>.new/`, hard-link blob tak berubah, flush, satu `rename` ke `v<N>`); crash meninggalkan versi lama atau baru; tolak tulis bila lewat kuota atau disk penuh (`no_room`, `:462-475`). Submit sinkron di thread pemanggil (`:969-972`). Berkas identik di `P:` dan `W:` (`diff -q` kosong).
- `skuza-oss/vodka#1324`: `polarized` belum memvalidasi ukuran blob `u32` dan partial read (`B23`). Port `xgamesave.rs:1072-1078` lebih dulu (risiko kecil), lalu `order.rs` FIFO di balik switch.
- Backup sebelum uji: tutup game, salin seluruh folder `<title id>/` (berisi `saves` dan `settings.ini`) ke luar prefix. Menghapus `target/wineprefix-play` menghapus save dan `settings.ini`. `winmac.toml` `data_dir` bisa memindahkan save ke luar prefix.
- `settings.ini` (menu F10) menang atas env (`P:README.md:155-157`). Sebelum A/B, cek berkas ini; bila hasil tidak mengikuti env, opsi tersimpan di sana penyebabnya.
- Kompatibilitas save lintas `P`/`W`: `HIPOTESIS` kompatibel (modul identik), belum diuji.

### 7.5 Prasyarat lingkungan

| kebutuhan | nilai | bukti / status di mesin ini |
|---|---|---|
| Hardware/OS | Apple Silicon, macOS 15+ (`P:setup.sh:17-18`); FG MetalFX butuh macOS 26 (`P:tools/macos/launcher/Launch.swift:41, 131`) | Mac17,2 M5, macOS 27.2.1 (`26B131`) |
| Rosetta 2 | Wajib (`arch -x86_64 /usr/bin/true`, `P:setup.sh:19`) | Terpasang (Wine x86_64 jalan di log) |
| Xcode CLT | Wajib (`P:setup.sh:20`) | CLT terpasang, Swift 6.4.2, SDK 27.2 (+26.5, 26, 27). **Xcode penuh tidak ada**: `xctrace`, `metal`, `metal-shaderconverter` absen (`L:preflight.log`) |
| Homebrew | `rustup llvm lld mingw-w64 bison flex pkgconf` (`P:setup.sh:21, 31`) | `L:homebrew.log` ada |
| Rust | Toolchain **1.98.1** (`P:rust-toolchain.toml:1-5`, profile minimal, `rustfmt clippy`, target file `x86_64-pc-windows-msvc`); `setup.sh` menambah `x86_64-pc-windows-gnullvm` (`:48-49`). **`1.88` = MSRV** (`P:Cargo.toml:10`), bukan versi terpasang | `cargo 1.98.1` (`L:preflight.log`) |
| Target build | `x86_64-pc-windows-gnullvm` via `P:.cargo/config.toml` + `tools/macos/gnullvm-cc.sh`; uji MSC di `x86_64-apple-darwin` | Inkonsistensi `msvc` vs `gnullvm` di `rust-toolchain.toml` vs `P:docs/macos.md:20` (`B38`) |
| mingw-w64 | `x86_64-w64-mingw32-gcc` untuk bridge: `sh tools/macos/metal-bridge.sh target/metal "$(brew --prefix)/bin/x86_64-w64-mingw32-gcc"` (`P:setup.sh:147-149`; `P:README.md:82`) | `target/metal/{x86_64-unix,x86_64-windows}` sudah ada |
| CrossOver Wine | Dibangun dari sumber CodeWeavers (`build-crossover-wine.sh`) ke `target/wine-cx`, dengan pustaka x86_64 dari `build-deps.sh` (`P:setup.sh:61-75`; `P:docs/macos.md:26, 137`) | `wine-11.0` (`P:docs/astra-lab.md`); `L:wine-build.log`, `L:wine-deps.log` |
| GPTK / D3DMetal | **GPTK 4.0 beta 3+** (`Game_Porting_Toolkit*.dmg` di `~/Downloads` atau `GPTK_DMG`) → `Evaluation*.dmg` → `redist/lib/external/D3DMetal.framework` **dan** `redist/wine` (`P:setup.sh:82-116`; `P:docs/macos.md:53`; `P:README.md:81`). Bukan D3DMetal 3.0 bawaan CrossOver 26.2/26.3 | 4.0b3 di `~/Library/Application Support/GPTKPatcher/Toolkits/4.0b3/`. Menyalin `external` saja tidak cukup (`B12`) |
| `libmetalirconverter.dylib` | `target/wine-cx/lib/external/D3DMetal.framework/Versions/A/Resources/` (`WINMAC_MSC_LIB`, `P:tools/macos/repro-native.sh:15`; `P:crates/winmac-metal-host/src/msc.rs:219`). Untuk tes MSC host: `DYLD_LIBRARY_PATH` ke direktori `Resources` GPTK | Terverifikasi lewat `L:msc-before-retry.log` dan `L:probe-before.log` |
| Disk | ≥15 GB bebas sebelum Wine dibangun (`P:setup.sh:24-26`) + cache shader (tanpa batas terdokumentasi) | Ukuran cache `BELUM TERUKUR` |
| Waktu | Build pertama ~1 jam (`P:setup.sh:9`; `P:README.md:80`) | — |
| RAM headroom | Tanpa cek keras di `setup.sh`. RAM ≤32 GiB → `METAL_BUDGET_GB` = 45 % (`P:tools/macos/play-main-mac.sh:107-108`) = 7,2 GiB; sisa untuk macOS/Wine/guest. `recommendedMaxWorkingSetSize` 11,84 GiB (saran). Angka overhead `context.md` §3.1 `TIDAK TERVERIFIKASI` | Swap terpakai 752,50 MiB saat preflight (sebelum game) |
| Folder kerja | Folder tanpa spasi; build besar lewat symlink `~/Library/Caches/winmac-macos` (`P:setup.sh:51-59`) | — |
| Game | Salinan legal sendiri, path di luar repo (`P:README.md:83`; `P:winmac.example.toml:3`) | **Executable belum ada** |
| App launcher | Tidak dinotarisasi; Gatekeeper "Open Anyway" | Build gagal di SDK 27.2 (`B13`) |

---

## 8. Pertanyaan Terbuka & Daftar `TIDAK TERVERIFIKASI`

### 8.1 Pertanyaan terbuka untuk kepala/user

1. Densitas dan jarak gambar untuk baseline: default launcher (0.5/0.5/0.7) atau contoh README (0.25/0.25/0.5 + `METALFX_SHARPNESS=0.4`)?
2. Titik dan rute adegan `kota`, `interior`, `HP`, `kamera HP`, `berkendara` (koordinat/save tetap) belum ditetapkan.
3. Apakah hash exe yang akan dipakai cocok dengan gerbang `b99f876b…4239e93` untuk `UPSCALER_MODE=balanced`?
4. Apakah Xcode penuh akan dipasang (untuk `xctrace`, Instruments Metal System Trace, CLI `metal-shaderconverter`)?
5. Perangkat ukur latency (kamera 120/240 fps) tersedia?
6. Mode FG target F4: MetalFX FG default (`METALFX_FG=1`) atau MVFG (`mvfg2x`)?
7. Status kerja di `astra/phase-1` (`0cd8cd3`, `6eb0d51`, `0e496f4`, berkas `P:docs/astra-lab.md`): dipakai sebagai titik awal F1, atau F1 mulai dari `6feb802`?

### 8.2 Daftar `TIDAK TERVERIFIKASI`

1. FP32 TFLOPS GPU Apple M5 (tidak ada angka resmi).
2. Daya GPU M5 dan Series S.
3. Parameter numerik Series S: DRS min/max, level AF, mip bias, cascade shadow, skala LOD, persentase crowd/traffic, parameter AO/fog/tone.
4. `1% low` desktop RTX 3050 6GB.
5. Definisi resmi field `worksShare` dan `lab.score` di PortWatch.
6. Kausalitas `CB_SHADER_MASK` → HP gelap (`B1`); apakah layar HP disampel dari volume alpha.
7. Kausalitas `PRESENT_COMPOSITE` + `AMBIENT=estimate` → kedip eksposur.
8. Apakah title menyalakan bit reset upscaler saat kamera HP dibuka.
9. Efek `pairs.rs` ke partikel/asap dan "shadow kotak" di Metal; penerimaan MSC untuk `WaveSize(32)`, ballot 64-bit 2×32, root CBV `b128 space1`, SRV tabel Tier-3 1-DWORD.
10. Kesetaraan `one_console_wave` (`P:crates/winmac-shader/src/emit/lockstep.rs:893`) dengan `loop_barriers` `vodka`.
11. Sinkronisasi `larpcity/larp#6509` di `vodka` `v0.7.3`.
12. `#4326` dan `#1320` hanya tercatat di `V:CHANGELOG.md:158`, `:162`; efek runtime di Metal.
13. Dampak plain read tanpa staging di `P:crates/winmac-hle/src/modules/dstorage.rs:842-848`.
14. Angka 19–24 op f16native, −13–15 % GPU busy, ~600 MiB Bind VRAM, +4,4 % FPS subrender `v0.7.3`.
15. Build `libdeflate`/`libopus` untuk `x86_64-pc-windows-gnullvm`; flag SSE4.1/AVX2 di clang.
16. Nilai RAM yang dibaca Wine untuk budget `inflate_cache` dan `keep_mb`.
17. Isi crate `fast-bcpack 0.2.0`.
18. Pelepasan `Call` pada task ditolak di `P:crates/winmac-hle/src/modules/xasync.rs`.
19. Klaim §2.2 `context.md` (LOC per crate) dan "tidak berbagi common ancestor" `polarized`↔`vodka`.
20. Lisensi upstream `outcome/VI-Ultrawide`, `fsr4-native-macos`, dependensi `tracy-client`, manifest launcher Tauri.
21. Satuan depth bias float Apple GPU vs aturan D3D12; format shadow map title (D24 atau bukan).
22. Pertumbuhan cache shader tanpa batas.
23. Kompatibilitas save lintas `P`/`W`.
24. Apakah `fps=` di `metal frame summary` menghitung frame sintetis FG.
25. `UAV_SIZE_LEVEL0` dan `HALVES_WHOLE_WAVE_LDS` efektif (bergantung profil title user).
26. Apakah title mengubah kualitas gambar menurut device type Series S/X.
27. Semua proyeksi `context.md`: 70 % → 83–87 %, target fase 77/82/85 %, 26–30 FPS, 1 % low 20–24 FPS, `+33 ms`/`−8–10 ms`, `+3,4 ms`/batch, overhead memori §3.1, "Series X OOM".


---

## 9. Rencana Build F1–F5 (Fase 0: rencana saja, belum dieksekusi)

### 9.1 Aturan umum

- **Penegasan:** angka 77 %, 82 %, 85 % di `context.md` **bukan bukti** dan **bukan kriteria lulus** fase mana pun. Angka itu proyeksi tanpa pengukuran. Kriteria lulus di bawah hanya berupa ambang terukur relatif terhadap baseline §6.4 yang masih `BELUM TERUKUR`.
- Urutan sumber: (1) cherry-pick selektif `sahib453/WinMac` (`781f76d`) sesuai tabel §2 dan §3 Prioritas Gabungan; (2) port `skuza-oss/vodka` per fitur, satu fitur per commit; (3) fitur yang bug upstream-nya masih terbuka (`larpcity/larp#<n>` atau `skuza-oss/vodka#<n>` berstatus open) **ditahan** sampai upstream menutupnya atau A/B lokal membuktikan aman.
- Setiap fitur baru masuk di balik switch `WINMAC_*` dengan **default aman** (mati atau perilaku lama). Default baru dinyalakan hanya sesudah A/B lulus.
- Rollback per commit: `git revert <commit>` + switch kembali ke default mati. Satu commit = satu perubahan = satu ID bug atau satu fitur.
- Baseline awal: ukur ulang matriks §6.4 di `6feb802` (atau titik awal F1 yang disepakati, §8.1 no. 7) sebelum commit F1 pertama. Pengecekan kode memakai `git show 6feb802:<path>`.

### 9.2 Gerbang wajib per commit

1. `cargo test -p winmac-shader -p winmac-core -p winmac-game` (baseline `L:host-before.log`: 440/0/12).
2. `tools/macos/test-wine.sh -p winmac -p winmac-loader -p winmac-game` (baseline `L:wine-before.log`: 165/0/3).
3. `msc_tests` (`x86_64-apple-darwin`, `WINMAC_REQUIRE_MSC=1`, `DYLD_LIBRARY_PATH` ke `Resources` GPTK; baseline 3/3) + `tools/metal/msc-smoke` (jalur library/DXIL `MSC SMOKE PASS`; jalur CLI butuh `metal-shaderconverter`, `B36`).
4. Rebuild bridge: `sh tools/macos/metal-bridge.sh target/metal "$(brew --prefix)/bin/x86_64-w64-mingw32-gcc"`.
5. A/B gameplay: satu variabel per pasangan, 3 run per varian, interleaved (§6.3). **Regresi >5 %** pada GPU avg, native FPS, 1 % low, atau hitch ≥50 ms → `git revert` atau switch mati.
6. Commit yang menyentuh translasi shader atau kunci cache: 1 run pemanasan terbuang sebelum A/B (§7.3).

### 9.3 F1: kebenaran render (`B1`, `B2`, `B6`, `B3`, `B8`)

| langkah | isi | switch (default) | bukti lulus |
|---|---|---|---|
| F1.1 | Guard RTT non-depth ≤1024 di cabang `lazy_targets_enabled()` (`P:crates/winmac-gpu/src/descriptor/metal.rs:2665-2677`). **`HIPOTESIS`**: `LAZY_TARGETS` default mati (K7) dan 1120 > 1024 lolos guard, jadi langkah termurah = pertahankan `LAZY_TARGETS=0` | `WINMAC_METAL_LAZY_TARGETS=0` | Tidak ada frame hitam di adegan `HP`/`kamera HP` 3 run |
| F1.2 | Clear awal RT di pembuatan `MTLTexture` (`P:crates/winmac-gpu/src/metal/texture.rs:2026`) dan remake `RT_COMPRESS` (`:1874-1886, 2362-2380`), bukan lewat `UNZERO_RT` (K10, K21) | switch baru, default mati | Flash hitam/sampah hilang; log `"made again with shader write"` dicek |
| F1.3 | `ALPHA_LIGHT=0.25` (`P:crates/winmac-gpu/src/alpha_light.rs:17-20`) sebagai varian A/B, bukan default | `WINMAC_ALPHA_LIGHT=0` | Interior/HP lebih terang tanpa kabut terang interior kembali (cek visual + screenshot pasangan) |
| F1.4 | Reset history FG/temporal: buang 1–2 batch FG sesudah cut kamera/buka HP; hormati bit reset title (`P:tools/macos/metal-bridge.sh:7491, 3558`) | switch baru, default mati | Ghosting `B3`/`B8` turun pada rekaman 120 fps |
| F1.5 | Barrier sinkron & readback: celah konkret dulu (resolve MSAA dibuang `B14`, copy dibuang `B15`, occlusion `B16`), lalu evaluasi `WINMAC_METAL_BARRIER_GROUPS` dan readback exposure `skuza-oss/vodka#1048` | per fitur, default mati | Log `"a multisample resolve was dropped"` / `"a texture copy was dropped"` = 0; `gpu_errors=0` |
| F1.6 | Shadow (`B6`): A/B `WINMAC_RAY_SKIP=activate` dan `WINMAC_METAL_RT_COMPRESS=0`; investigasi depth bounds (`B17`) dan bias D24 (`B18`) | default tetap | Shadow lokal muncul tanpa kilat ubin putih |

Kriteria keluar F1: `B1`, `B2`, `B6`, `B3`, `B8` punya akar masalah terbukti lewat bisect runtime dan bukti sesudah, atau tetap `OPEN` dengan catatan. Tidak ada regresi >5 %.

### 9.4 F2: memori, HLE, dekompresi

| langkah | isi | switch (default) |
|---|---|---|
| F2.1 | Budget Metal 7,2–7,5 GiB (`METAL_BUDGET_GB` 45 % = 7,2 GiB, `P:tools/macos/play-main-mac.sh:107-108`) + governor tekanan | `WINMAC_METAL_GOVERNOR*`, default lama |
| F2.2 | Pager `low_ram`, `inflate_cache` (`WINMAC_INFLATE_CACHE_MB` default 0), deflate/opus dari `vodka` per fitur (§3) | default mati |
| F2.3 | Cache shader & save: validasi blob `xgamesave` `skuza-oss/vodka#1324` (`B23`) lalu `order.rs` FIFO; dstorage staging (`B22`) | default mati untuk FIFO |

Kriteria keluar F2: headroom sistem ≥1,5 GiB; 30 menit adegan `kota` tanpa OOM atau GPU fault; `vm.swapusage` < 1,5 GiB; peak `currentAllocatedSize` < 8,2 GiB; hitch ≥50 ms turun −35 % dibanding baseline. Semua target ini terukur lewat `memwatch.sh` + log (§6.2).

### 9.5 F3: performa GPU (`B7`, `B9`, `B10`)

| langkah | isi |
|---|---|
| F3.1 | Port shader HLSL `vodka` satu per commit (§3, daftar 37 + 72 diff), masing-masing di balik switch |
| F3.2 | Detile tekstur di GPU; `sahib453/WinMac` `f69a873` (bukti sintetik `P:docs/astra-lab.md`, bukan gameplay) |
| F3.3 | Reuse hasil zoom/streaming; promoted bindings (teknik #15 §5.5) sesudah perubahan ABI disepakati |

Kriteria keluar F3: GPU avg ≤36 ms dan 1 % low ≥20 FPS pada adegan `kota` FG off, 3 run. 1 % low butuh Instruments atau video (§6.2).

### 9.6 F4: pacing, latency, operasional (`B4`, `B5`, `B13`)

- Mode FG `mvfg2x` dengan target tampilan 52–60 FPS di layar 120 Hz; MetalFX FG tetap pembanding (§8.1 no. 6).
- Preset `tools/macos/sets/m5-16gb-seriess.txt` (isi `16gb.txt` + switch memori yang tidak di-`d`) dan skrip `tools/macos/play-m5.sh` yang meng-`export` override `play-main-mac.sh` sebelum `exec tools/macos/repro-native.sh` (§4.5, §7.1).
- GUI: perbaiki `B13` dengan `typealias LauncherState<Value> = SwiftUI.State<Value>` + `@LauncherState` di `SetupGuide.swift` (terverifikasi build `arm64` di SDK 27.2 pada salinan luar repo) atau pin `SDKROOT=MacOSX26.5.sdk` di `Build Launcher.command`. Tambah langkah build GUI penuh ke gerbang karena tes yang hanya mengompilasi `Launch.swift` tidak menangkapnya.
- Cache, save, prasyarat: dokumentasikan run pemanasan, backup `<title id>/`, dan daftar §7.5.
- Latency `B5` diukur kamera 120/240 fps (≥20 sampel, median + p95). `+33 ms` dan `−8–10 ms` tidak dipakai sebagai target sampai terukur.

### 9.7 F5: verifikasi akhir

- Sesi 60 menit stabil (campuran 5 adegan) tanpa crash, OOM, atau `gpu_errors`.
- Verifikasi ulang `B1`–`B11` dan `B12`+ sesuai protokol 8 langkah `docs/bug-register.md`; tiap status final butuh bukti sesudah.
- Laporan akhir: matriks §6.4 diisi ulang (sebelum vs sesudah), daftar commit + switch, daftar bug yang tetap `OPEN`/`BLOCKED-HW`.
- Sekali lagi: 77/82/85 % tidak dipakai sebagai bukti maupun kriteria lulus.
