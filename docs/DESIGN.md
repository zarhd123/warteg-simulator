# Warteg Simulator — Design Guide (v1)

Keputusan desain Bos, 2026-12-01. Ini yang dipakai semua layar.

## Gaya

- **Ilustrasi chibi 2D tampak samping**, cel-shading lembut, garis tepi agak tebal.
- Bukan pixel, bukan 3D, bukan isometrik.
- Kenapa: tampak samping paling gampang dikerjain sendiri di Godot; chibi menarik di
  Play Store; gambar belum sempurna pun tetap keliatan imut, bukan kaku.
- Beda dari Warung Life (lebih realistis): Warteg Simulator lebih hangat dan enak dilihat.
- Fokus visual: nampan lauk, uap nasi, kursi plastik, antrian siang.

## Warna (konsisten di semua layar)

| Nama | Hex | Pakai |
|---|---|---|
| Krem dinding | `#FFF3E0` | latar dinding |
| Kayu jati | `#8B5E3C` | counter, meja, kusen |
| Kuning plang | `#F4A261` | plang, aksen hangat |
| Coral sambal | `#E76F51` | aksen, sambal, tombol penting |
| Teal | `#2A9D8F` | kursi plastik, tombol utama |
| Tinta teks | `#264653` | teks |

## Huruf

Rounded dan tegas, seperti plang warteg yang dirapikan.

## Layout — portrait, satu tangan

- **Atas:** hari, jam, omzet, stok.
- **Tengah:** dapur, counter, pelanggan.
- **Bawah:** tombol Tonton Iklan, Upgrade, Tutup Toko.

## Aset v1 (sedikit saja)

Satu interior, satu eksterior, satu bos, 3–4 tipe pelanggan, ikon bahan,
beberapa furniture upgrade. Gambar digenerate AI dulu, lalu dirapikan di
Krita atau GIMP.

## Referensi

- `docs/design-reference-exterior.png` — tampak luar: plang "Nasi Rames 10rb",
  bos melayani di counter, antrian siang (kantoran), TV bola, QRIS, kipas,
  kursi plastik, motor, ojek, dan warung saingan "Warung Mawar" di seberang.
- `docs/design-reference-main-screen.png` — mock layar utama (portrait): bar hari/
  jam/omzet, bar stok (Nasi, Ayam Goreng, Tempe, Sayur Asem, Minyak), interior
  dengan bos di balik counter dan nampan lauk, antrian pelanggan dengan wajah
  mood, tombol Tonton Iklan / Upgrade / Tutup Toko.
- Angka omzet di mock layar utama cuma contoh tampilan, bukan target penghasilan.

## Catatan

- Prototipe web (`index.html`) bersifat landscape dan tampilannya lebih sederhana —
  ia membuktikan loop dan ekonomi game, bukan desain visual ini.
- Prototipe Godot mengikuti panduan ini, mulai dari layar masak dan layani pelanggan.
