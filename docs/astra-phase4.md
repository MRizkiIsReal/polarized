# Fase 4: Present, Tearing, Latency & Default Config pada M5 16 GB

15 Desember 2026. Branch lokal `astra/phase-5`. Seluruh pekerjaan lokal Fase 4 selesai dan diverifikasi tanpa executable game `.exe`. Bukti visual 120 fps (`B4`), pengukuran latensi kamera >= 20 sampel (`B5`), dan target tampilan 52–60 FPS `mvfg2x` tetap menunggu sesi gameplay pada executable pengguna.

## 1. Commit dan Perubahan

| Commit | Perubahan | File | Verifikasi lokal |
|---|---|---|---|
| `b171e90` | Backport `WinMac 363238d`: `WINMAC_METAL_PRESENT_DEPTH` (default `1`, batas `1..3`) mengontrol jumlah present in-flight pada worker submit Metal. Nilai `1` meminimalkan latensi antrean (`B5`); nilai `2` mengizinkan overlap encode frame n+1 saat GPU mengeksekusi frame n. | `crates/winmac-gpu/src/metal/queue.rs` | Kompilasi & test Wine `winmac` lulus |
| `d8c43ee` | Tambah `WINMAC_INPUT_POLL_MS` (default `8` ms di kode Rust, rentang `2..=16` ms) untuk mengurangi latensi polling host input (mouse look, keyboard, controller) bagi `B5`. Sensitivitas mouse tetap independen terhadap interval poll karena `MouseLook::step_velocity` menghitung `dt` nyata. | `crates/winmac-hle/src/modules/gameinput.rs`, `docs/tuning.md` | `cargo test -p winmac-hle input_poll_interval` + suite `winmac-hle` 148 lulus |
| `6a259b9` | Tambah flag `--pacing` pada `tools/macos/score-window.py` untuk menghitung `p50/p95/p99` frametime, `judder p50/p95` (selisih antar-frame berurutan `|dt[i] - dt[i-1]|`), deteksi `bimodal yes/no`, serta histogram bucket grid 120 Hz (`<=17`, `17-25`, `25-34`, `34-42`, `42-50`, `>50` ms) untuk verifikasi `B4`. | `tools/macos/score-window.py`, `tools/macos/tests/score-window.sh` | `tools/macos/tests/score-window.sh` lulus (steady vs bimodal) |
| `871e0de` | Finalisasi peluncur `tools/macos/play-m5.sh` dan preset `tools/macos/sets/m5-16gb-seriess.txt`: Series S, `RAYS=0` terkunci, FSR 4 Lite (fallback MetalFX temporal), `WINMAC_METAL_DISPLAY_SYNC=1` (cegah tearing), `WINMAC_METAL_PRESENT_DEPTH=1` (latensi minimum), `WINMAC_INPUT_POLL_MS=4` (250 Hz), auto-aktif `WINMAC_FG_PACE_GPU=1` saat `WINMAC_FG_MODE=mvfg2x/3x` dipilih, seluruh opsi tetap bisa ditimpa lewat env. | `tools/macos/play-m5.sh`, `tools/macos/sets/m5-16gb-seriess.txt`, `tools/macos/tests/ambient-defaults.sh` | `sh -n` + `tools/macos/tests/ambient-defaults.sh` lulus |
| `73b743c` | Ekspos 4 kontrol Fase 4 di GUI macOS `WinMac.app` (`Display sync`, `Presents in flight`, `MVFG pacing source`, `Input poll interval`) dan sinkronisasi 3 preset cepat bergaya Vodka (`Performance`, `Balanced (M5)`, `Quality (Series S)`). | `tools/macos/launcher/{Launch,App}.swift` | `Build Launcher.command`, `codesign --verify --strict`, `lipo -verify_arch arm64`, `tests/Launcher.swift`, dan 19/19 `tests/Maintenance.swift` lulus |

## 2. Switch `WINMAC_*` Baru & Default Aman

| Switch | Default Rust / Bridge | Default `play-m5.sh` | Fungsi |
|---|---|---|---|
| `WINMAC_METAL_PRESENT_DEPTH` | `1` (batas `1..3`) | `1` | Batas present in-flight (`1` = latensi minimum, `2` = overlap encode/GPU) |
| `WINMAC_INPUT_POLL_MS` | `8` (batas `2..16`) | `4` | Interval polling host input dalam milidetik (`4` = 250 Hz) |
| `WINMAC_METAL_DISPLAY_SYNC` | `1` (aktif) | `1` | Sinkronisasi present dengan refresh layar (cegah tearing `B4`) |
| `WINMAC_FG_PACE_GPU` | `0` (mati) | `1` bila `WINMAC_FG_MODE=mvfg2x/3x` | Pacing batch MVFG dari `GPUEndTime` alih-alih wall-clock present |

## 3. Keputusan Backport yang Ditolak / Ditahan di Fase 4

- `WinMac 47ee61d` (`WINMAC_METALFX_PREWARM` + log `fg_idle`): tidak di-cherry-pick langsung karena bergantung pada infrastruktur `mfx_prewarm` lebih awal di `metal-bridge.sh` yang belum ada di `polarized`, berkonflik dengan jalur MVFG/FSR4 kustom, serta akan memperbesar ukuran `tools/macos/metal-bridge.sh` yang sudah melewati batas policy 512 KiB. `polarized` tetap memakai `WINMAC_PREWARM` dan default FSR 4 Lite pada `play-m5.sh`.

## 4. Hasil Suite Pengujian Lokal

- `cargo test -p winmac-shader -p winmac-core -p winmac-game`: **449 lulus**, 0 gagal, 12 diabaikan.
- `cargo test -p winmac-hle`: **148 lulus**, 0 gagal, 1 diabaikan.
- `tools/macos/test-wine.sh -p winmac -p winmac-loader -p winmac-game`: **171 lulus**, 0 gagal, 3 diabaikan.
- `tools/macos/tests/score-window.sh`: lulus (format lama + `--pacing` steady & bimodal).
- `tools/macos/tests/ambient-defaults.sh`: lulus (pencahayaan, pemilihan bridge FSR 4, RT-off lock, dan default/override Fase 4).
- `Build Launcher.command` + `codesign --verify --strict` + `lipo -verify_arch arm64` + `tests/Launcher.swift` + 19/19 `tests/Maintenance.swift`: lulus.
- `cargo build --release --target x86_64-pc-windows-gnullvm -p winmac`: diverifikasi membangun biner rilis `winmac.exe`.

## 5. Perintah Verifikasi Runtime (Saat `.exe` Tersedia)

Uji pacing `B4` dan deteksi judder bimodal (mode `mvfg2x` vs MetalFX FG vs FG off, masing-masing 3 run):

```sh
WINMAC_METAL_FRAME_TIMES=1 WINMAC_FG_MODE=mvfg2x \
  tools/macos/play-m5.sh "/path/to/game.exe" 2>&1 | tee "bench-logs/b4-mvfg2x-$(date +%Y%m%d-%H%M%S).log"
tools/macos/score-window.py --pacing 120 180 bench-logs/b4-mvfg2x-*.log
```

Uji A/B latensi antrean present (`B5`, bandingkan `PRESENT_DEPTH=1` vs `2` dan `INPUT_POLL_MS=8` vs `4` dengan kamera 120/240 fps minimal 20 sampel per kondisi):

```sh
WINMAC_METAL_FRAME_TIMES=1 WINMAC_METAL_PRESENT_DEPTH=1 WINMAC_INPUT_POLL_MS=4 \
  tools/macos/play-m5.sh "/path/to/game.exe" 2>&1 | tee "bench-logs/b5-d1-p4-$(date +%Y%m%d-%H%M%S).log"
```
