# Plan & Goal Terkunci — `polarized` Metal Native + FSR 4 + Backport `vodka` v0.7.3 (M5 Base 16 GB)

- **Basis kerja:** `/Users/mhariririzkihabibi/Desktop/myownbuild/polarized` (branch `astra/phase-3`, HEAD `45a4035`)
- **Target perangkat:** MacBook Pro M5 base (10-core GPU, 16 GB UMA, 153 GB/s), profil **Xbox Series S** (`series-x` dilarang di 16 GB)
- **Keputusan final:**
  - **Jalur grafis:** Metal native (`WINMAC_GPU=metal`), **tanpa CrossOver/D3DMetal**.
  - **Upscaler:** **FSR 4 Metal native** (`fsr4-native-macos` sudah terpasang di `~/Library/Application Support/fsr4-native-macos`), **skip DLSS / DLSS 5 total**.
  - **Prioritas visual vs performa:** **Balance** — GPU frame time **30–35 ms** (maks 40 ms) dengan penurunan kualitas visual seminimal mungkin (Series S tajam, hanya pangkas pass berat yang sedikit terasa).
  - **Frame Generation:** **FSR 4 + FG 2× (`mvfg2x` / `WINMAC_METALFX_FG=1`) WAJIB aktif bersamaan sebagai konfigurasi bermain default** (bukan opsional). Mode FG Off hanya disimpan sebagai saklar cadangan/uji.

---

## 1. Goal Terukur & Batas Fisika Jujur

| Metrik | Target Akhir | Catatan Jujur |
|---|---|---|
| **Visual** | Series S tajam + **FSR 4** → 1080p (`RAYS=0`, `ambient estimate`) | Penurunan visual seminimal mungkin; bukan Ultra/Series X (OOM di 16 GB) |
| **Native FPS (in-game)** | **28–30 FPS** (1% low **≥20 FPS**) | Pangkas ~15–25 ms dari baseline ~48–64 ms GPU |
| **GPU Frame Time (`ms/frame`)** | **Rata-rata 30–35 ms** (rentang **30–40 ms** saat FG 2× ON) | Diverifikasi lewat log profil kota; batas keras 10-core/153 GB/s dilaporkan apa adanya |
| **Display FPS (FG 2×)** | **56–60 FPS** stabil | `mvfg2x` (bukan `mvfg3x`) agar ghosting & penalti latensi minimal |
| **Input Latency** | **FG Off:** ditekan ke **~35–45 ms** · **FG 2× ON:** ditekan ke lantai fisika **~55–70 ms** | Hukum fisika: FG 2× di 30 FPS native wajib menahan 1 frame nyata (+33,3 ms), jadi input latency total tidak bisa 30–35 ms saat FG ON |
| **Stabilitas 16 GB** | **Nol crash / nol OOM / nol swap thrash** (sesi panjang), audio XMA mulus | Guard RAM + mip budget 16 GB (`m5-16gb-seriess.txt`) |
| **GUI** | **Aplikasi macOS Swift native (`Polarized.app`)** berbasis Metal port | Satu klik: preset M5 16 GB FSR 4, saklar FG 2×, profil GPU, bersih cache, impor save aman |

---

## 2. Rencana Eksekusi 6 Fase

### Fase 1 — Port FSR 4 Metal + Optimasi Bridge WinMac v0.1.6 (Skip DLSS)
- Cherry-pick/port selektif dari `upstream/main` (`WinMac` v0.1.6) ke `polarized`:
  - **FSR 4 + FG 2×:** `42d13ca` (FSR 4 di Metal), `2d891d0` (FG 2× tetap aktif bersama FSR 4), `db5af7b` (hemat motion sample saat FG re-init), `47ee61d` (background prewarm scaler).
  - **Guard `WinMac#118`:** validasi adapter FSR 4 lewat `tools/macos/fsr4/smoke.sh` pada `~/Library/Application Support/fsr4-native-macos`; pastikan fallback bersih ke MetalFX Temporal jika driver gagal, tanpa abort.
  - **Optimasi GPU Metal langsung dari WinMac v0.1.6:** `313d6f9` (paired shadow blur + back-off), `a42ff56` (reuse gathered depth di ambient), `6ac3fe4` (threadgroup 16×48 ambient), `0642fba` (reuse Metal encoder bindings), `6a788b6` (rect clear tanpa shader write).
- **Verifikasi:** `tools/macos/fsr4/smoke.sh` lulus, rebuild bridge Metal (`WINMAC_BUILD_FSR4=1`), `cargo test -p winmac-shader -p winmac-core -p winmac-game`, dan `tools/macos/test-wine.sh`.

### Fase 2 — Backport Inti Non-NVIDIA `vodka` v0.7.3 (`8ae22b0`)
- Port komponen dari `/Users/mhariririzkihabibi/Desktop/myownbuild/references/vodka` yang relevan untuk Apple Silicon (skip total DLSS/NGX/Streamline/Reflex DLL):
  1. **`fast-bcpack 0.2.0`** + batch tulis DirectStorage 16 MiB (dekompresi tekstur 2× lebih cepat, kurangi stutter berkendara).
  2. **CPU pacing & scheduling:** `PriorityMode::Demand`, `WORKER_QUANTUM=1`, `back_list()` lepas dari queue lock, default 6 subrender worker untuk M5 10-core.
  3. **DirectStorage burst & mip compaction latar:** `RwLock` mip map, heap teardown asinkron dengan bypass saat tekanan memori 16 GB.
  4. **Fix audio XMA (`#416`):** stabilitas buffer & mixer agar suara tidak putus di beban tinggi.
  5. **Optimasi shader lintas-GPU:** audit & port *shadow lane-pairing* dan *skip empty-wave lighting* (`WINMAC_EARLY_DEPTH` sudah ada di `polarized`).
- **Verifikasi:** unit/Wine test suite + `msc_tests` hijau, zero regresi memori 16 GB.

### Fase 3 — Profil GPU M5 Nyata & Pangkas Beban ~50 ms → 30–35 ms
- Ambil 1 sesi profil 3–5 menit di area kota lag memakai `WINMAC_METAL_GPU_TIMES=2`.
- Potong 3–5 pass GPU terberat dari data profil tanpa merusak visual inti (balance):
  - Kalibrasi skala render internal **FSR 4** (uji A/B ~50–58% menuju 1080p, mis. 960×540 / 1056×594).
  - Kunci `RAYS=0`, `WINMAC_AMBIENT=estimate`, shadow/post-FX budget yang muat di 30–35 ms.
  - Simpan hasil terukur ke `tools/macos/sets/m5-16gb-seriess.txt` (semua nilai terdokumentasi + switch `WINMAC_*` aman).
- **Lolos jika:** median GPU **30–35 ms** (p95 ≤40 ms) di kota, native **28–30 FPS**, 1% low ≥20 FPS, screenshot A/B tetap tajam.

### Fase 4 — Minimalkan Latensi & Stabilkan FG 2× (`mvfg2x`)
- Terapkan pembatasan antrean `max_frames_in_flight=1`, *late CPU tick* di bridge Metal, dan jalur present non-queued/VRR-friendly.
- Uji A/B dua mode terukur:
  - **Balance + FG 2× (`mvfg2x`):** tampilan 56–60 FPS, GPU frame time 30–35 ms (maks 40 ms), input latency ditekan ke lantai fisika (~55–70 ms), bebas ghosting/tearing parah.
  - **Low-Latency (FG Off):** native 28–30 FPS, input latency ~35–45 ms.

### Fase 5 — GUI macOS Native (`Polarized.app`)
- Upgrade launcher Swift di `tools/macos/launcher/` (tanpa CrossOver/WebView2, tanpa opsi DLSS):
  - Preset satu-klik **M5 16GB Balance — FSR 4 (28–30 FPS / 30–35 ms)**.
  - Pemilih model **FSR 4** (Lite / Lite+pixfix / Full) + status instalasi & tombol repair otomatis (`c638118`, `a70475a`).
  - Saklar **FG 2× (`mvfg2x`)** vs **Low-Latency (FG Off)** dengan keterangan jujur soal latensi.
  - Tombol **Profil GPU 1-Klik (`WINMAC_METAL_GPU_TIMES=2`)**, pembersih cache shader/pipeline, dan impor save aman (salin, bukan pindah).

### Fase 6 — Benchmark A/B & Uji Stabilitas Akhir 16 GB
- 3 run A/B per konfigurasi (baseline vs akhir) di area kota yang sama.
- Uji main panjang (bebas crash, bebas OOM/swap thrash di 16 GB, audio stabil).
- Laporan akhir: tabel sebelum/sesudah (FPS native, GPU ms, p99 frametime, 1% low, puncak RAM/VRAM), daftar switch `WINMAC_*`, dan catatan jujur bila ada bagian yang mentok batas hardware M5 base.
