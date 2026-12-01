# Warteg Simulator — data game (port dari js/config.js prototipe web).
# Semua angka ekonomi & gameplay. Modal tiap menu = jumlah harga bahan.
class_name WartegData
extends RefCounted

const START_MONEY := 100000
const SECONDS_PER_GAME_HOUR := 20.0
const PREP_SECONDS := 120.0
const BASE_PATIENCE := 40.0
const PATIENCE_KIPAS_BONUS := 10.0
const BASE_SEATS := 4
const KURSI_BONUS_SEATS := 4
const REP_START := 3.0
const REP_HAPPY := 0.06
const REP_ANGRY := -0.08
const REP_NO_ANGRY_DAY_BONUS := 0.2
const REP_CATERING_FAIL := -0.5
const CATERING_FINE := 50000
const CATERING_PAY_MULTIPLIER := 1.5
const MARKET_FLUCTUATION := 0.20

# Event (Bagian 2): peluang per hari, kecuali Jumat/Lebaran.
const POWER_OUT_CHANCE := 0.10   # mati listrik: kipas+TV mati, sabar -5 dtk
const DEBT_CHANCE := 0.05        # nyutang: 5% pelanggan bayar besok
const DEBT_PAY_CHANCE := 0.75   # utang yang akhirnya dibayar (sisanya hangus)
const RIVAL_CHANCE := 0.08       # saingan buka: pelanggan -15% sampai papan L2
const RIVAL_SPAWN_MULT := 1.176 # interval spawn / 0.85
const POWER_PATIENCE_PENALTY := 5.0
# Lebaran: hari ke-30..32 tutup; hari ke-27..29 katering banjir (porsi x2).
const LEBARAN_START := 30
const LEBARAN_CLOSED_DAYS := 3
const LEBARAN_RUSH_DAYS := 3
const LEBARAN_CATERING_MULT := 2

# Iklan reward (simulasi; AdMob sungguhan butuh akun Bos — lihat ads.gd).
const AD_REWARD_INGREDIENTS := 5  # +5 tiap bahan
const AD_COOK_BOOST_DAYS := 1    # masak 2x cepat selama 1 hari
const AD_REMOVE_PRICE := 25000   # hapus iklan sekali bayar

# Palet DESIGN.md
const COL_CREAM := Color("#FFF3E0")
const COL_TEAK := Color("#8B5E3C")
const COL_SIGN_YELLOW := Color("#F4A261")
const COL_CORAL := Color("#E76F51")
const COL_TEAL := Color("#2A9D8F")
const COL_INK := Color("#264653")

const INGREDIENTS := [
	{"id": "beras", "name": "Beras", "base": 2000, "unit": "kg"},
	{"id": "ayam", "name": "Ayam", "base": 6000, "unit": "kg"},
	{"id": "tempe", "name": "Tempe", "base": 1000, "unit": "papan"},
	{"id": "sayur", "name": "Sayur", "base": 1000, "unit": "ikat"},
	{"id": "telur", "name": "Telur", "base": 2000, "unit": "butir"},
	{"id": "minyak", "name": "Minyak", "base": 1000, "unit": "L"},
	{"id": "teh", "name": "Teh", "base": 1000, "unit": "bungkus"},
	{"id": "cabai", "name": "Cabai", "base": 1000, "unit": "ons"},
]

# Modal = jumlah harga bahan: Rames 4rb, Ayam 7rb, Tempe 2rb, Asem 2rb,
# Telur 3rb, Sambal 1rb, Es Teh 1rb, Paket 9rb.
const MENUS := [
	{"id": "rames", "name": "Nasi Rames", "short": "Rames", "price": 10000, "cook_time": 15, "kind": "main", "weight": 30, "needs": {"beras": 1, "sayur": 1, "tempe": 1}},
	{"id": "ayam", "name": "Ayam Goreng", "short": "Ayam", "price": 13000, "cook_time": 25, "kind": "main", "weight": 20, "needs": {"ayam": 1, "minyak": 1}},
	{"id": "tempe", "name": "Tempe Goreng", "short": "Tempe", "price": 5000, "cook_time": 10, "kind": "main", "weight": 12, "needs": {"tempe": 1, "minyak": 1}},
	{"id": "asem", "name": "Sayur Asem", "short": "Asem", "price": 5000, "cook_time": 12, "kind": "main", "weight": 10, "needs": {"sayur": 1, "cabai": 1}},
	{"id": "telur", "name": "Telur Dadar", "short": "Telur", "price": 7000, "cook_time": 12, "kind": "main", "weight": 12, "needs": {"telur": 1, "minyak": 1}},
	{"id": "sambal", "name": "Sambal", "short": "Sambal", "price": 3000, "cook_time": 5, "kind": "addon", "weight": 0, "needs": {"cabai": 1}},
	{"id": "esteh", "name": "Es Teh", "short": "Es Teh", "price": 4000, "cook_time": 5, "kind": "drink", "weight": 10, "needs": {"teh": 1}},
	{"id": "paket", "name": "Paket Kenyang", "short": "Paket", "price": 16000, "cook_time": 25, "kind": "main", "weight": 6, "needs": {"beras": 1, "ayam": 1, "teh": 1}},
]

const WAVES := [
	{"id": "pagi", "name": "Pagi — Buruh", "start_hour": 7, "end_hour": 9, "interval": 10.0, "type": "buruh"},
	{"id": "siang", "name": "Siang — Kantoran", "start_hour": 11, "end_hour": 13, "interval": 8.0, "type": "kantoran"},
	{"id": "malam", "name": "Malam — Tetangga", "start_hour": 17, "end_hour": 20, "interval": 9.0, "type": "tetangga"},
]

const CUSTOMER_TYPES := {
	"buruh": {"name": "Buruh", "color": "#e67e22"},
	"kantoran": {"name": "Kantoran", "color": "#2c3e50"},
	"tetangga": {"name": "Tetangga", "color": "#27ae60"},
}

const UPGRADES := [
	{"id": "kompor2", "name": "Kompor 2", "desc": "Masak 2 menu sekaligus", "price": 50000},
	{"id": "kursi", "name": "Kursi +4", "desc": "+4 pelanggan bisa duduk", "price": 30000},
	{"id": "kipas", "name": "Kipas", "desc": "Pelanggan sabar +10 detik", "price": 25000},
	{"id": "qris", "name": "QRIS", "desc": "+10% tips dari kantoran", "price": 40000},
	{"id": "papan2", "name": "Papan Nama L2", "desc": "Plang besar — saingan tidak lagi kurangi pelanggan", "price": 60000},
]

# Sprite Bagian 1 (godot/assets/) per menu & tipe pelanggan.
const MENU_ICONS := {
	"rames": "res://assets/icons/nasi.png",
	"ayam": "res://assets/icons/ayam_goreng.png",
	"tempe": "res://assets/icons/tempe.png",
	"asem": "res://assets/icons/sayur_asem.png",
	"telur": "res://assets/icons/telur.png",
	"sambal": "res://assets/icons/sambal.png",
	"esteh": "res://assets/icons/es_teh.png",
	"paket": "res://assets/icons/paket.png",
}
const CUSTOMER_SPRITES := {
	"buruh": "res://assets/characters/buruh.png",
	"kantoran": "res://assets/characters/kantoran.png",
	"tetangga": "res://assets/characters/tetangga.png",
	"ojek": "res://assets/characters/ojek.png",
	"bos": "res://assets/characters/bos.png",
}

const CATERING_OPTIONS := [
	{"menu_id": "rames", "portions": 15},
	{"menu_id": "ayam", "portions": 10},
	{"menu_id": "paket", "portions": 8},
]

const WEEKDAYS := ["Senin", "Selasa", "Rabu", "Kamis", "Jumat", "Sabtu", "Ahad"]

static func menu_by_id(menu_id: String) -> Dictionary:
	for m in MENUS:
		if m["id"] == menu_id:
			return m
	return {}

static func ingredient_by_id(ing_id: String) -> Dictionary:
	for g in INGREDIENTS:
		if g["id"] == ing_id:
			return g
	return {}

static func menu_cost(menu: Dictionary) -> int:
	var c := 0
	for k in menu["needs"]:
		c += int(ingredient_by_id(k)["base"]) * int(menu["needs"][k])
	return c

static func rupiah(n: int) -> String:
	var neg := n < 0
	var s := str(abs(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.right(3) + out
		s = s.left(s.length() - 3)
	out = s + out
	return ("-Rp " if neg else "Rp ") + out

static func wave_at_hour(h: float) -> Dictionary:
	for w in WAVES:
		if h >= float(w["start_hour"]) and h < float(w["end_hour"]):
			return w
	return {}
