# Warteg Simulator — state & logika game (tanpa node, bisa dites headless).
# Fase: pasar -> masak (persiapan 120 dtk, jam berhenti) -> layani -> laporan.
class_name WartegState
extends RefCounted

var day := 1
var hour := 6.0
var money := WartegData.START_MONEY
var rep := WartegData.REP_START
var ingredients := {}
var stock := {}
var prices := {}
var phase := "pasar"
var prep_left := 0.0
var cook_jobs := []
var customers := []
var seats := WartegData.BASE_SEATS
var patience_bonus := 0.0
var tip_rate := 0.0
var upgrades_owned := {}
var catering := {}
var served_count := 0
var angry_count := 0
var omzet := 0
var tips := 0
var spent := 0
var catering_earned := 0
var fines := 0
var event_today := ""
var events_today: Array = []
var power_out := false
var rival_active := false
var debts: Array = []
var debt_collected := 0
var debt_lost := 0
var debt_pending := 0
var cook_boost_days := 0
var double_revenue := false
var ad_bonus := 0
var _last_report := {}
var _spawn_timer := 0.0
var _next_customer_id := 1
var rng := RandomNumberGenerator.new()

func _init(p_seed: int = 12345) -> void:
	rng.seed = p_seed
	for g in WartegData.INGREDIENTS:
		ingredients[g["id"]] = 0
	for m in WartegData.MENUS:
		stock[m["id"]] = 0

func start_day() -> void:
	# Tagih utang yang jatuh tempo hari ini (nyutang): 75% dibayar, sisanya hangus.
	debt_collected = 0
	debt_lost = 0
	var kept_debts: Array = []
	for d in debts:
		if int(d["due_day"]) == day:
			if rng.randf() < WartegData.DEBT_PAY_CHANCE:
				money += int(d["amount"])
				debt_collected += int(d["amount"])
			else:
				debt_lost += int(d["amount"])
		else:
			kept_debts.append(d)
	debts = kept_debts
	debt_pending = 0
	for d in debts:
		debt_pending += int(d["amount"])
	# Harga pasar hari ini: naik-turun +-20%, dibulatkan ke 100.
	prices.clear()
	for g in WartegData.INGREDIENTS:
		var f := 1.0 + rng.randf_range(-WartegData.MARKET_FLUCTUATION, WartegData.MARKET_FLUCTUATION)
		prices[g["id"]] = int(round(int(g["base"]) * f / 100.0)) * 100
	hour = 6.0
	phase = "pasar"
	prep_left = WartegData.PREP_SECONDS
	cook_jobs.clear()
	customers.clear()
	served_count = 0
	angry_count = 0
	omzet = 0
	tips = 0
	spent = 0
	catering_earned = 0
	fines = 0
	ad_bonus = 0
	double_revenue = false
	_last_report = {}
	_spawn_timer = 0.0
	events_today.clear()
	power_out = false
	# Lebaran: tutup 3 hari (hari 30-32, lalu tiap 30 hari).
	if day >= WartegData.LEBARAN_START and (day - WartegData.LEBARAN_START) % 30 < WartegData.LEBARAN_CLOSED_DAYS:
		event_today = "Lebaran — warteg tutup 3 hari, selamat Idul Fitri!"
		events_today.append("lebaran")
		phase = "laporan"
		catering = {"menu_id": "", "portions": 0, "done": 0, "pay": 0, "finished": true, "failed": false}
		_last_report = {
			"day": day, "omzet": 0, "tips": 0, "catering": 0, "spent": 0,
			"fines": 0, "profit": 0, "served": 0, "angry": 0, "rep": rep,
			"money": money, "catering_done": 0, "catering_portions": 0,
			"catering_finished": true, "lebaran_closed": true,
			"debt_collected": debt_collected, "debt_lost": debt_lost, "ad_bonus": 0,
		}
		return
	# Event hari ini: Jumat ramai, atau hujan (acak 20%).
	var wd: String = WartegData.WEEKDAYS[(day - 1) % 7]
	var banner: Array[String] = []
	if wd == "Jumat":
		events_today.append("jumat")
		banner.append("Jumat ramai — pelanggan siang +30%")
	elif rng.randf() < 0.2:
		events_today.append("hujan")
		banner.append("Hujan — pelanggan -30%, es teh lebih laris")
	# Mati listrik (10%): kipas + TV mati, sabar pelanggan -5 dtk.
	if rng.randf() < WartegData.POWER_OUT_CHANCE:
		power_out = true
		events_today.append("mati_listrik")
		banner.append("MATI LISTRIK — kipas & TV mati, pelanggan -5 dtk sabar")
	# Saingan buka (8%, sekali sampai papan nama L2 dibeli).
	if not rival_active and not bool(upgrades_owned.get("papan2", false)) and rng.randf() < WartegData.RIVAL_CHANCE:
		rival_active = true
		events_today.append("saingan")
		banner.append("SAINGAN BUKA seberang jalan — pelanggan -15% (beli Papan Nama L2!)")
	elif rival_active:
		events_today.append("saingan")
		banner.append("Saingan seberang masih buka — pelanggan -15% (beli Papan Nama L2!)")
	event_today = " • ".join(banner)
	# Order katering hari ini (banjir x2 porsi 3 hari sebelum Lebaran).
	var opt: Dictionary = WartegData.CATERING_OPTIONS[rng.randi_range(0, WartegData.CATERING_OPTIONS.size() - 1)]
	var menu: Dictionary = WartegData.menu_by_id(opt["menu_id"])
	var portions := int(opt["portions"])
	var lebaran_rush := day >= WartegData.LEBARAN_START - WartegData.LEBARAN_RUSH_DAYS and day < WartegData.LEBARAN_START
	if lebaran_rush:
		portions *= WartegData.LEBARAN_CATERING_MULT
		events_today.append("lebaran_rush")
		event_today = ("Lebaran sebentar lagi — KATERING BANJIR (porsi x2)! " + event_today).strip_edges()
	catering = {
		"menu_id": opt["menu_id"],
		"portions": portions,
		"done": 0,
		"pay": portions * int(menu["price"]) * WartegData.CATERING_PAY_MULTIPLIER,
		"finished": false,
		"failed": false,
	}

func market_price(ing_id: String) -> int:
	return int(prices.get(ing_id, 0))

func buy_ingredient(ing_id: String, qty: int) -> bool:
	if phase != "pasar":
		return false
	var cost := market_price(ing_id) * qty
	if money < cost:
		return false
	money -= cost
	spent += cost
	ingredients[ing_id] = int(ingredients.get(ing_id, 0)) + qty
	return true

func open_shop() -> bool:
	if phase != "pasar":
		return false
	phase = "masak"
	prep_left = WartegData.PREP_SECONDS
	return true

func cook_slots() -> int:
	return 2 if upgrades_owned.get("kompor2", false) else 1

func max_patience() -> float:
	# Mati listrik: bonus kipas hilang (kipas mati) + sabar -5 dtk.
	var p := WartegData.BASE_PATIENCE
	if not power_out:
		p += patience_bonus
	else:
		p -= WartegData.POWER_PATIENCE_PENALTY
	return p

func trigger_power_out() -> void:
	# Dipakai test/shot: paksa mati listrik sekarang juga.
	if power_out:
		return
	power_out = true
	if not events_today.has("mati_listrik"):
		events_today.append("mati_listrik")
	event_today = ("MATI LISTRIK — kipas & TV mati, pelanggan -5 dtk sabar" + (" • " + event_today if event_today != "" else ""))
	for c in customers:
		c["patience"] = maxf(float(c["patience"]) - WartegData.POWER_PATIENCE_PENALTY, 1.0)

func can_cook(menu_id: String) -> bool:
	if phase != "masak" and phase != "layani":
		return false
	if cook_jobs.size() >= cook_slots():
		return false
	var menu := WartegData.menu_by_id(menu_id)
	if menu.is_empty():
		return false
	for k in menu["needs"]:
		if int(ingredients.get(k, 0)) < int(menu["needs"][k]):
			return false
	return true

func start_cook(menu_id: String) -> bool:
	if not can_cook(menu_id):
		return false
	var menu := WartegData.menu_by_id(menu_id)
	for k in menu["needs"]:
		ingredients[k] = int(ingredients.get(k, 0)) - int(menu["needs"][k])
	# Hadiah iklan: masak 2x cepat hari ini.
	var cook_time := float(menu["cook_time"])
	if cook_boost_days > 0:
		cook_time *= 0.5
	cook_jobs.append({"menu_id": menu_id, "left": cook_time, "total": cook_time})
	return true

func _finish_cook(job: Dictionary) -> void:
	var menu_id: String = job["menu_id"]
	# Porsi yang dimasak masuk ke katering dulu bila menunya sama.
	if not bool(catering.get("finished", true)) and not bool(catering.get("failed", false)) and String(catering.get("menu_id", "")) == menu_id and int(catering.get("done", 0)) < int(catering.get("portions", 0)):
		catering["done"] = int(catering["done"]) + 1
		if int(catering["done"]) >= int(catering["portions"]):
			catering["finished"] = true
			money += int(catering["pay"])
			catering_earned += int(catering["pay"])
	else:
		stock[menu_id] = int(stock.get(menu_id, 0)) + 1

func pick_menu_for_customer() -> Dictionary:
	var total := 0
	for m in WartegData.MENUS:
		total += int(m["weight"])
	var r := rng.randi_range(0, maxi(total - 1, 0))
	for m in WartegData.MENUS:
		r -= int(m["weight"])
		if r < 0:
			return m
	return WartegData.MENUS[0]

func spawn_customer(cust_type: String = "") -> Dictionary:
	var wave := WartegData.wave_at_hour(hour)
	if cust_type == "":
		cust_type = String(wave.get("type", "tetangga"))
	var menu := pick_menu_for_customer()
	# Hujan: es teh lebih laris.
	if events_today.has("hujan") and rng.randf() < 0.3:
		menu = WartegData.menu_by_id("esteh")
	var c := {
		"id": _next_customer_id,
		"type": cust_type,
		"menu_id": menu["id"],
		"patience": max_patience(),
		"max_patience": max_patience(),
	}
	_next_customer_id += 1
	customers.append(c)
	return c

func spawn_customer_forced(cust_type: String, menu_id: String) -> Dictionary:
	var c := {
		"id": _next_customer_id,
		"type": cust_type,
		"menu_id": menu_id,
		"patience": max_patience(),
		"max_patience": max_patience(),
	}
	_next_customer_id += 1
	customers.append(c)
	return c

func serve_customer(customer: Dictionary) -> bool:
	var menu_id: String = customer["menu_id"]
	if int(stock.get(menu_id, 0)) <= 0:
		return false
	var menu := WartegData.menu_by_id(menu_id)
	stock[menu_id] = int(stock[menu_id]) - 1
	var price := int(menu["price"])
	var tip := 0
	if String(customer["type"]) == "kantoran" and tip_rate > 0.0:
		tip = int(round(price * tip_rate))
	var total := price + tip
	# Nyutang: tiap pelanggan ke-20 (5%) bayar besok, bukan sekarang.
	# Deterministik per ID supaya adil & bisa dites; utang ditagih di start_day.
	if int(customer["id"]) % 20 == 0:
		debts.append({"amount": total, "due_day": day + 1, "paid": false})
		debt_pending += total
	else:
		money += total
	omzet += price
	tips += tip
	rep = clampf(rep + WartegData.REP_HAPPY, 1.0, 5.0)
	served_count += 1
	customers.erase(customer)
	return true

func _expire_customer(customer: Dictionary) -> void:
	angry_count += 1
	rep = clampf(rep + WartegData.REP_ANGRY, 1.0, 5.0)
	customers.erase(customer)

func buy_upgrade(up_id: String) -> bool:
	if upgrades_owned.get(up_id, false):
		return false
	var up := {}
	for u in WartegData.UPGRADES:
		if u["id"] == up_id:
			up = u
	if up.is_empty():
		return false
	if money < int(up["price"]):
		return false
	money -= int(up["price"])
	spent += int(up["price"])
	upgrades_owned[up_id] = true
	match up_id:
		"kursi":
			seats = WartegData.BASE_SEATS + WartegData.KURSI_BONUS_SEATS
		"kipas":
			patience_bonus = WartegData.PATIENCE_KIPAS_BONUS
		"qris":
			tip_rate = 0.10
		"papan2":
			rival_active = false
	return true

func apply_ad_reward(reward_id: String) -> String:
	# Hadiah iklan reward — langsung masuk ke state game.
	match reward_id:
		"bahan":
			for g in WartegData.INGREDIENTS:
				ingredients[g["id"]] = int(ingredients.get(g["id"], 0)) + WartegData.AD_REWARD_INGREDIENTS
			return "Dapat +%d tiap bahan!" % WartegData.AD_REWARD_INGREDIENTS
		"cepat":
			cook_boost_days = WartegData.AD_COOK_BOOST_DAYS
			return "Masak 2x cepat hari ini!"
		"omzet":
			double_revenue = true
			return "Omzet tutup hari ini DOBEL!"
	return ""

func close_day() -> Dictionary:
	# Idempotent: tutup hari hanya dihitung sekali.
	if phase == "laporan" and not _last_report.is_empty():
		return _last_report
	# Katering gagal: denda + reputasi turun.
	if not bool(catering.get("finished", true)) and int(catering.get("done", 0)) < int(catering.get("portions", 0)):
		catering["failed"] = true
		money -= WartegData.CATERING_FINE
		fines += WartegData.CATERING_FINE
		rep = clampf(rep + WartegData.REP_CATERING_FAIL, 1.0, 5.0)
	if angry_count == 0:
		rep = clampf(rep + WartegData.REP_NO_ANGRY_DAY_BONUS, 1.0, 5.0)
	# Hadiah iklan: omzet hari ini dobel (uang ekstra = omzet hari ini).
	ad_bonus = 0
	if double_revenue:
		ad_bonus = omzet
		money += ad_bonus
		double_revenue = false
	if cook_boost_days > 0:
		cook_boost_days -= 1
	phase = "laporan"
	var profit := omzet + tips + catering_earned - spent - fines + ad_bonus
	_last_report = {
		"day": day,
		"omzet": omzet,
		"tips": tips,
		"catering": catering_earned,
		"spent": spent,
		"fines": fines,
		"profit": profit,
		"served": served_count,
		"angry": angry_count,
		"rep": rep,
		"money": money,
		"catering_done": int(catering.get("done", 0)),
		"catering_portions": int(catering.get("portions", 0)),
		"catering_finished": bool(catering.get("finished", false)),
		"debt_collected": debt_collected,
		"debt_lost": debt_lost,
		"debt_pending": debt_pending,
		"ad_bonus": ad_bonus,
	}
	return _last_report

func next_day() -> void:
	day += 1
	start_day()

func wave_name() -> String:
	var wave := WartegData.wave_at_hour(hour)
	if wave.is_empty():
		return ""
	return String(wave["name"])

func tick(delta: float) -> void:
	if phase == "pasar" or phase == "laporan":
		return
	if phase == "masak":
		prep_left -= delta
		# Masak selesai: jam mulai jalan.
		if prep_left <= 0.0:
			phase = "layani"
	else:
		hour += delta / WartegData.SECONDS_PER_GAME_HOUR
	# Tungku berjalan di fase masak & layani.
	var done_jobs := []
	for job in cook_jobs:
		job["left"] = float(job["left"]) - delta
		if float(job["left"]) <= 0.0:
			done_jobs.append(job)
	for job in done_jobs:
		cook_jobs.erase(job)
		_finish_cook(job)
	# Kesabaran pelanggan (hanya saat jam jalan; pelanggan yang baru
	# spawn di tick ini tidak ikut berkurang sabarnya).
	if phase == "layani":
		var expired := []
		for c in customers:
			c["patience"] = float(c["patience"]) - delta
			if float(c["patience"]) <= 0.0:
				expired.append(c)
		for c in expired:
			_expire_customer(c)
		# Spawn pelanggan selama gelombang.
		var wave := WartegData.wave_at_hour(hour)
		if not wave.is_empty() and customers.size() < seats:
			var interval := float(wave["interval"])
			if events_today.has("jumat"):
				interval *= 0.7
			elif events_today.has("hujan"):
				interval *= 1.4
			if rival_active:
				interval *= WartegData.RIVAL_SPAWN_MULT
			_spawn_timer += delta
			if _spawn_timer >= interval:
				_spawn_timer = 0.0
				spawn_customer()
	if hour >= 21.0:
		close_day()
