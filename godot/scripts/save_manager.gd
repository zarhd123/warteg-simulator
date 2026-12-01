# Warteg Simulator — simpan/muat progres ke file lokal (user://save.json).
# Disimpan: hari, uang, reputasi, upgrade, stok bahan & masakan, utang,
# status saingan, hadiah iklan aktif, hapus-iklan, dan mute suara.
class_name WartegSave
extends RefCounted

const SAVE_PATH := "user://save.json"

static func to_dict(state: WartegState, ads_removed: bool, muted: bool) -> Dictionary:
	return {
		"version": 2,
		"day": state.day,
		"money": state.money,
		"rep": state.rep,
		"ingredients": state.ingredients,
		"stock": state.stock,
		"upgrades_owned": state.upgrades_owned,
		"seats": state.seats,
		"patience_bonus": state.patience_bonus,
		"tip_rate": state.tip_rate,
		"rival_active": state.rival_active,
		"debts": state.debts,
		"cook_boost_days": state.cook_boost_days,
		"ads_removed": ads_removed,
		"muted": muted,
	}

static func save(state: WartegState, ads_removed: bool, muted: bool) -> bool:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_error("WartegSave: tidak bisa tulis %s (%s)" % [SAVE_PATH, FileAccess.get_open_error()])
		return false
	f.store_string(JSON.stringify(to_dict(state, ads_removed, muted)))
	f.close()
	return true

static func load_dict() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		return parsed
	return {}

static func apply_to_state(data: Dictionary, state: WartegState) -> void:
	state.day = int(data.get("day", 1))
	state.money = int(data.get("money", WartegData.START_MONEY))
	state.rep = float(data.get("rep", WartegData.REP_START))
	for k in state.ingredients.keys():
		state.ingredients[k] = int((data.get("ingredients", {}) as Dictionary).get(k, 0))
	for k in state.stock.keys():
		state.stock[k] = int((data.get("stock", {}) as Dictionary).get(k, 0))
	state.upgrades_owned.clear()
	for k in (data.get("upgrades_owned", {}) as Dictionary).keys():
		state.upgrades_owned[k] = bool((data.get("upgrades_owned", {}) as Dictionary)[k])
	state.seats = int(data.get("seats", WartegData.BASE_SEATS))
	state.patience_bonus = float(data.get("patience_bonus", 0.0))
	state.tip_rate = float(data.get("tip_rate", 0.0))
	state.rival_active = bool(data.get("rival_active", false))
	state.debts.clear()
	for d in (data.get("debts", []) as Array):
		if d is Dictionary:
			state.debts.append(d)
	state.cook_boost_days = int(data.get("cook_boost_days", 0))

static func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)
