# M5 16 GiB · Pengukuran lokal 15 Desember 2026

Pengukuran ini membandingkan **biaya refresh tekstur** pada kode awal `6feb802` dan salinan yang hanya memuat [perubahan f69a873](https://github.com/sahib453/WinMac/commit/f69a873d6d2e2a91543abf7e588fd8aede96c53d). Belum ada executable game. FPS, 1% low, jarak pandang, kualitas gambar, swap saat gameplay, tearing dan latensi input **belum terukur**. Jangan menambahkan selisih mikrodetik di bawah ke waktu frame game.

## Kontrol eksperimen

- Apple M5 10 GPU, 17.179.869.184 byte RAM, macOS 27.2.1 (26B131), Rust 1.98.1. CrossOver Wine hasil build skrip repo, `wine --version` memberi `wine-11.0`. Compiler target `x86_64-pc-windows-gnullvm`. Log di `bench-logs/phase0/` lokal, diabaikan Git. Diagnostik tambahan di `../phase-logs/`.
- Probe `MTLCreateSystemDefaultDevice` dalam `device.log` mengembalikan `recommendedMaxWorkingSetSize=12713115648` (11,84 GiB). Ini rekomendasi sistem, tidak menjamin aman pada beban tersebut. BC, MetalFX temporal, interpolasi, dan dukungan Metal 4 FX terdeteksi. NSScreen melaporkan maksimum 120 Hz dan rentang interval 8,33–41,67 ms. Refresh aktual selama gameplay belum terukur.
- `preflight.log` memuat hash SHA-256 identik untuk `tools/macos/sets/16gb.txt` dan WinMac v0.1.6. `version-before.log` mengonfirmasi delapan variabel dimuat dan versi awal aplikasi 0.1.1. Tidak ada penimpaan preset untuk mempercepat tes.
- Bangun kedua varian dengan `cargo bench --locked -p winmac-formats --bench tex_refresh --target x86_64-pc-windows-gnullvm --no-run`. Simpan executable terpisah. Jalankan tiap executable melalui `target/wine-cx/bin/wine` dengan `WINEPREFIX=$PWD/target/wineprefix`. Dua seri, satu pemanasan per varian tiap seri (indeks 0), enam pasangan tiap seri dengan urutan A/B dan B/A bergantian. Log `{trial,repeat}/{before,probe}-[0-6].log`. Ringkasan `pooled.txt` memakai median dari 12 median per varian, perubahan relatif terhadap median awal.
- [Fixture](../crates/winmac-formats/benches/tex_refresh.rs) mengubah satu halaman 64 KiB dalam tekstur 4096² dengan 13 mip per iterasi, 26 iterasi per run. Salinan memori resident menggantikan pembacaan melalui kernel, jadi porsi biaya komparasi di sini bisa lebih besar daripada dalam game.

## Hasil dalam mikrodetik

| Operasi | Format | Awal | f69a873 | Perubahan |
|---|---|---:|---:|---:|
| Perbandingan changed_runs | BC7 | 788,55 | 488,65 | −38,03% |
| Perbandingan changed_runs | RGBA8 | 3.146,60 | 2.193,75 | −30,28% |
| Refresh seluruh mip | BC7 | 2.484,85 | 2.159,20 | −13,11% |
| Refresh seluruh mip | RGBA8 | 10.443,55 | 9.066,80 | −13,18% |
| Refresh mip terdampak | BC7 | 1.193,75 | 846,55 | −29,08% |
| Refresh mip terdampak | RGBA8 | 4.757,45 | 3.344,90 | −29,69% |
| Detile parsial saja | BC7 | 1,00 | 1,00 | 0,00% |
| Detile parsial saja | RGBA8 | 1,65 | 1,70 | +3,03% |

Kontrol detile parsial BC7 naik 5,26% di seri pertama lalu 0% di seri kedua. RGBA8 berubah −5,88% lalu +6,25%. Keduanya bergerak dalam rentang 0,10 µs antarvarian. Timer ini membungkus `detile` tanpa `changed_runs` (fixture baris 223–230). Tidak ada regresi >5% pada metrik utama refresh di kedua seri. Perubahan hanya membandingkan 256 byte sekaligus, tanpa mengurangi mip atau resolusi. Verifikasi lagi setelah integrasi.

## Baseline pengujian sebelum patch

| Pemeriksaan | Hasil | Log |
|---|---|---|
| Shader, core, game di host | 440 lulus, 12 diabaikan | host-before.log |
| winmac, loader, game via Wine | 165 lulus, 3 diabaikan | wine-before.log |
| GPU dan format via Wine dengan GPTK lengkap | 1.208 lulus, 47 diabaikan | wine-gpu-complete-before.log |
| Konversi wajib x86_64-apple-darwin | 3 lulus dengan WINMAC_REQUIRE_MSC=1 | msc-before-retry.log |
| Compute fixture pada M5, dua offset tabel untuk setiap jalur | Semua 64 nilai per kasus benar, tidak ada penulisan di luar view | msc-lib-before.log dan msc-dxil-before.log |

**Keterbatasan alat.** Command Line Tools tidak menyertakan xctrace, metal atau metal-shaderconverter di Mac ini. Skrip `tools/metal/msc-smoke/run.sh` gagal setelah menulis DXIL. Untuk pengujian alternatif, `../phase-logs/msc-probe.rs` memakai `winmac_metal_host::msc` dan library GPTK 4.0b3 x86_64, memeriksa ukuran grup dan layout, lalu menjalankan contoh `msc_smoke.exe` melalui Wine dengan host Metal. Ulangi dengan `MSC_SMOKE_DXIL` untuk konversi di host. Ini menguji fixture compute, belum mencakup seluruh shader pengganti. Tetapkan `DYLD_LIBRARY_PATH` ke direktori Resources GPTK dan jalankan Cargo dari `rustup which cargo` untuk tes MSC wajib. Percobaan awal memakai fallback path gagal menemukan library.

**Setup B12.** Dua tes alias gagal bahkan secara serial jika hanya direktori external GPTK yang disalin. Dengan prefix sama, tiga pasang uji di `../phase-logs/alias-{wine-cx,test-wine-gptk}-{1,2,3}.log` menghasilkan 9/11 vs 11/11 saat direktori wine juga dipasang sesuai `setup.sh`. Pemeriksaan ini memerlukan host D3D12 lama (`alias.rs:602`, `host.rs:292`). Backend game tetap Metal. Tidak ada bukti kaitan dengan HP.

**Build B13.** `gui-before.log` memperlihatkan macro SwiftUI.State tidak ditemukan pada CLT Swift 6.4.2 SDK 27.2. Build dengan SDKROOT MacOSX26.5.sdk lulus kode tanda tangan ad hoc dan arsitektur arm64. Probe SDK 27.2 pada salinan sementara dengan typealias yang memilih property wrapper SwiftUI.State juga lulus kompilasi penuh. Tes Swift launcher yang hanya mengompilasi Launch.swift tidak mendeteksi masalah ini.
