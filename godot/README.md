# Warteg Simulator — Prototipe Godot

Prototipe Godot 4.x (portrait 720x1280) dari Warteg Simulator, mengikuti
`../docs/DESIGN.md`. Layar masak + layani pelanggan sudah bisa dimainkan
satu hari penuh: pasar pagi → masak → 3 gelombang pelanggan → tutup +
laporan omzet. Angka ekonomi sama dengan prototipe web (`../js/config.js`).

## Menjalankan

Butuh Godot 4.x (diuji dengan 4.7.2). Binary tidak ikut di-commit; unduh dari
https://github.com/godotengine/godot/releases (file `*_linux.x86_64.zip`),
lalu:

```sh
# dari root repo
./tools/godot --path godot/
```

atau buka folder `godot/` di editor Godot dan tekan F5.

## Struktur

- `project.godot` — nama, portrait 720x1280, GL Compatibility.
- `main.tscn` — scene utama (Control) + skrip `scripts/main.gd`.
- `scripts/game_data.gd` — data: bahan, 8 menu, gelombang, upgrade, palet.
- `scripts/game_state.gd` — logika game murni (tanpa node): pasar, masak,
  pelanggan, reputasi, katering, upgrade, tutup hari.
- `scripts/main.gd` — UI: bar atas (hari/jam/omzet/reputasi), stok, dapur,
  etalase, pelanggan, tombol Tonton Iklan / Upgrade / Tutup Toko.
- `scripts/test_sim.gd` — test simulasi headless (23 cek).
- `scripts/shot.gd` — tangkap screenshot di bawah Xvfb (dev-only).
- `scripts/debug_layout.gd` — dump layout tree (dev-only).
- `screenshots/` — hasil screenshot Xvfb (pasar + layani).

## Verifikasi

```sh
./tools/godot --headless --path godot/ -s res://scripts/test_sim.gd
# TEST LULUS (semua cek ok), exit 0
```

## Belum ada

Iklan reward / hapus iklan (tombol masih placeholder), suara, event lanjutan
(mati listrik, nyutang, saingan, Lebaran), save progres, sprite asli
(placeholder digambar dengan node Godot; sprite AI-generate + Krita/GIMP
nanti menggantikannya), export Android.
