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
	_last_report = {}
	_spawn_timer = 0.0
	# Event hari ini: Jumat ramai, atau hujan (acak 20%).
	var wd: String = WartegData.WEEKDAYS[(day - 1) % 7]
	if wd == "Jumat":
		event_today = "Jumat ramai — pelanggan siang +30%"
	elif rng.randf() < 0.2:
		event_today = "Hujan — pelanggan -30%, es teh lebih laris"
	else:
		event_today = ""
	# Order katering hari ini.
	var opt: Dictionary = WartegData.CATERING_OPTIONS[rng.randi_range(0, WartegData.CATERING_OPTIONS.size() - 1)]
	var menu: Dictionary = WartegData.menu_by_id(opt["menu_id"])
	catering = {
		"menu_id": opt["menu_id"],
		"portions": int(opt["portions"]),
		"done": 0,
		"pay": int(opt["portions"]) * int(menu["price"]) * WartegData.CATERING_PAY_MULTIPLIER,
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
	return WartegData.BASE_PATIENCE + patience_bonus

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
	cook_jobs.append({"menu_id": menu_id, "left": float(menu["cook_time"]), "total": float(menu["cook_time"])})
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
	if event_today.begins_with("Hujan") and rng.randf() < 0.3:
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
	money += price + tip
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
	return true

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
	phase = "laporan"
	var profit := omzet + tips + catering_earned - spent - fines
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
			if event_today.begins_with("Jumat"):
				interval *= 0.7
			elif event_today.begins_with("Hujan"):
				interval *= 1.4
			_spawn_timer += delta
			if _spawn_timer >= interval:
				_spawn_timer = 0.0
				spawn_customer()
	if hour >= 21.0:
		close_day()
