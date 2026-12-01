# Warteg Simulator

Jadi bos warteg di Jakarta: belanja bahan di pasar pagi, masak menu hari itu,
layani pelanggan bergelombang, terima order katering, dan upgrade warteg dari
gerobak ke lesehan. Prototipe web tahap 1 — bagian masak dan layani sudah bisa
dimainkan. Bahasa Indonesia. Uang game dari jualan (nanti: iklan reward +
hapus iklan + skin), bukan dari medsos.

## Cara main

Buka `index.html` di browser (atau `npx serve .` lalu buka `http://localhost:3000`).
Tidak perlu build, tidak ada aset eksternal, tidak ada network saat main.

1. **Pasar pagi** — beli bahan (beras, ayam, tempe, sayur, telur, minyak, teh,
   cabai). Modal awal Rp 100.000. Harga naik-turun ±20% tiap hari.
2. **Persiapan (120 detik)** — masak menu hari ini sebelum warteg buka.
3. **Layani 3 gelombang** — pagi (buruh), siang (kantoran, terbesar), malam
   (tetangga). Pelanggan pesan menu, sabar 40 detik. **Klik pelanggan** untuk
   menyajikan. Kalau stok habis, dia pulang marah dan reputasi turun.
4. **Katering** — satu order per hari (mis. 12 porsi), deadline sebelum tutup
   21:00, bayar ~1,5x harga eceran. Gagal = denda Rp 50.000 + reputasi turun.
   Porsi yang dimasak otomatis masuk ke katering dulu.
5. **Tutup + laporan** — omzet, biaya bahan, untung/rugi, reputasi. Beli
   upgrade (Kompor 2, Kursi +4, Kipas, QRIS), lalu hari berikutnya.
6. **Event** — Hujan (pelanggan -30%, Es Teh lebih laris) dan Jumat
   (pelanggan siang +30%).

## Menu

| Menu | Harga | Modal | Masak |
|---|---|---|---|
| Nasi Rames | 10rb | 4rb | 15 dtk |
| Ayam Goreng | 13rb | 7rb | 25 dtk |
| Tempe Goreng | 5rb | 2rb | 10 dtk |
| Sayur Asem | 5rb | 2rb | 12 dtk |
| Telur Dadar | 7rb | 3rb | 12 dtk |
| Sambal (addon) | 3rb | 1rb | 5 dtk |
| Es Teh | 4rb | 1rb | 5 dtk |
| Paket Kenyang | 16rb | 9rb | 25 dtk |

## Struktur kode

- `js/config.js` — angka ekonomi, menu, gelombang, upgrade, event
- `js/state.js` — state game, pergantian hari (harga, event, katering)
- `js/market.js` — jual-beli bahan
- `js/cooking.js` — slot masak
- `js/customers.js` — pelanggan datang, sabar, dilayani
- `js/render.js` — gambar kanvas + panel DOM
- `js/main.js` — loop game, mesin fase, input klik
- `test/playtest.mjs` — simulasi 2 hari penuh dari Node (`node test/playtest.mjs`)
- `test/shots.mjs` — screenshot 3 fase via Playwright headless

## Playtest (bot pemain, seed 12345)

- Hari 1: omzet Rp 205.000 (katering selesai Rp 144.000), belanja Rp 94.300,
  **untung Rp 110.700**, 9 dilayani, 6 marah, reputasi 3.0 → 3.1.
- Hari 2: omzet Rp 245.500 (katering selesai Rp 175.500), belanja Rp 102.800,
  **untung Rp 142.700**, 8 dilayani, 7 marah, reputasi 3.1 → 3.0.
- Total 2 hari: 17 pelanggan, untung Rp 253.400, uang Rp 100.000 → Rp 303.400.
- Tanpa error console di semua fase (dicek via screenshot headless).

## Screenshot

- `screenshots/pasar-pagi.png` — pasar pagi
- `screenshots/layani-siang.png` — gelombang siang (kantoran)
- `screenshots/laporan-tutup.png` — laporan tutup + toko upgrade

## Belum ada (tahap berikutnya)

- Iklan reward & tombol hapus iklan (monetisasi) — butuh integrasi AdMob
- Suara & animasi pelanggan jalan masuk/keluar
- Event lanjutan: listrik padam, pelanggan nyutang, saingan di seberang, Lebaran
- Simpan progres (localStorage) & banyak hari/cabang
- Port Godot 2D untuk Android / Google Play

Lisensi: MIT.
