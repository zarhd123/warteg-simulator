# Warteg Simulator — modul iklan (SATU tempat semua kode iklan).
#
# Saat ini: iklan reward SIMULASI. Main menampilkan layar "iklan" simulasi
# singkat (panel + hitung mundur), lalu pemain pilih 1 dari 3 hadiah dan
# hadiah langsung masuk ke state game via WartegState.apply_ad_reward().
# Hapus-iklan sekali bayar (Rp 25.000) tersimpan di save dan mematikan
# tombol iklan.
#
# Sambung AdMob nanti (butuh akun AdMob Bos — JANGAN hardcode ID iklan):
# 1. Pasang plugin AdMob Godot (mis. godot-admob / Poing Studios) dan isi
#    App ID + Rewarded Ad Unit ID dari AdMob console Bos.
# 2. Set `backend` ke BACKEND_ADMOB, isi `admob_rewarded_unit_id`.
# 3. Implementasikan _show_admob_rewarded() memanggil plugin: muat iklan,
#    tampilkan, dan panggil _on_admob_rewarded() saat user selesai nonton.
# API yang dipakai main.gd (show_rewarded / is_removed / remove_ads)
# TIDAK berubah — ganti backend saja.
class_name WartegAds
extends RefCounted

enum Backend { SIMULATED, ADMOB }

const REWARDS := [
	{"id": "bahan", "name": "Bahan Extra", "desc": "+5 tiap bahan dapur"},
	{"id": "cepat", "name": "Masak 2x Cepat", "desc": "Semua masakan 2x cepat hari ini"},
	{"id": "omzet", "name": "Omzet Dobel", "desc": "Omzet tutup toko hari ini dobel"},
]

var backend: int = Backend.SIMULATED
var ads_removed := false
var admob_rewarded_unit_id := ""  # diisi dari AdMob console Bos, JANGAN hardcode
var admob_app_id := ""            # diisi dari AdMob console Bos, JANGAN hardcode

func is_removed() -> bool:
	return ads_removed

func can_show() -> bool:
	return not ads_removed

func is_admob_ready() -> bool:
	return backend == Backend.ADMOB and admob_rewarded_unit_id != "" and admob_app_id != ""

func remove_ads() -> void:
	ads_removed = true

func reward_by_id(reward_id: String) -> Dictionary:
	for r in REWARDS:
		if r["id"] == reward_id:
			return r
	return {}

# Dipanggil plugin AdMob saat iklan reward selesai ditonton (nanti).
# Main memanggil ini juga setelah iklan simulasi selesai.
func on_reward_earned() -> bool:
	return can_show()
