# Warteg Simulator — test simulasi headless.
# Jalankan: godot --headless --path godot/ -s res://scripts/test_sim.gd
# Membuktikan loop: beli -> masak -> sajikan -> uang naik; sabar habis -> marah;
# katering terisi -> bayar; tutup hari -> laporan. Keluar 0 bila semua lulus.
extends SceneTree

var _fails := 0

func check(cond: bool, label: String) -> void:
	if cond:
		print("ok: ", label)
	else:
		_fails += 1
		print("FAIL: ", label)

func _initialize() -> void:
	var state := WartegState.new(12345)
	state.start_day()
	check(state.phase == "pasar", "fase awal pasar")
	check(state.money == 100000, "uang awal Rp 100.000")

	# 1. Belanja di pasar.
	var bought := true
	bought = bought and state.buy_ingredient("beras", 5)
	bought = bought and state.buy_ingredient("ayam", 3)
	bought = bought and state.buy_ingredient("sayur", 3)
	bought = bought and state.buy_ingredient("tempe", 3)
	bought = bought and state.buy_ingredient("minyak", 3)
	bought = bought and state.buy_ingredient("teh", 3)
	bought = bought and state.buy_ingredient("cabai", 3)
	check(bought, "beli 7 bahan di pasar")
	check(state.money < 100000 and state.money > 0, "uang berkurang setelah belanja")

	# 2. Buka warteg, masak menu yang BUKAN menu katering (supaya masuk stok).
	check(state.open_shop(), "buka warteg -> fase masak")
	var cat_menu: String = state.catering["menu_id"]
	var test_menu := "ayam"
	if cat_menu == "ayam":
		test_menu = "tempe"
	var price: int = WartegData.menu_by_id(test_menu)["price"]
	check(state.start_cook(test_menu), "masak %s dimulai" % test_menu)
	state.tick(float(WartegData.menu_by_id(test_menu)["cook_time"]) + 1.0)
	check(int(state.stock.get(test_menu, 0)) == 1, "stok %s jadi 1 setelah matang" % test_menu)

	# 3. Layani pelanggan: uang naik sebesar harga menu.
	var money_before := state.money
	var c := state.spawn_customer_forced("kantoran", test_menu)
	check(state.serve_customer(c), "sajikan %s ke kantoran" % test_menu)
	check(state.money == money_before + price, "uang naik Rp %d setelah melayani" % price)
	check(state.served_count == 1, "1 pelanggan dilayani")
	check(state.rep > WartegData.REP_START, "reputasi naik setelah dilayani")

	# 4. Pelanggan kehabisan sabar -> marah, reputasi turun.
	# (Pindah ke fase layani dulu supaya jam & sabar berjalan.)
	state.phase = "layani"
	state.hour = 11.0
	var rep_before := state.rep
	var c2 := state.spawn_customer_forced("buruh", test_menu)
	state.tick(45.0)
	check(state.angry_count == 1, "1 pelanggan pergi marah (sabar habis)")
	check(state.rep < rep_before, "reputasi turun setelah pelanggan marah")

	# 5. Katering: masak sampai porsi terpenuhi -> dibayar.
	# (Bekukan jam di fase masak supaya hari tidak keburu tutup.)
	state.phase = "masak"
	state.prep_left = 9999.0
	state.ingredients["beras"] = 50
	state.ingredients["ayam"] = 50
	state.ingredients["sayur"] = 50
	state.ingredients["tempe"] = 50
	state.ingredients["minyak"] = 50
	state.ingredients["teh"] = 50
	state.ingredients["cabai"] = 50
	var pay: int = state.catering["pay"]
	var portions: int = state.catering["portions"]
	money_before = state.money
	for i in range(portions):
		if not state.start_cook(cat_menu):
			break
		state.tick(float(WartegData.menu_by_id(cat_menu)["cook_time"]) + 1.0)
	check(bool(state.catering["finished"]), "katering %s selesai (%d porsi)" % [cat_menu, portions])
	check(state.money == money_before + pay, "katering dibayar Rp %d" % pay)

	# 6. Upgrade: kipas (+10 sabar) dan kompor 2 (2 tungku).
	state.money = 200000
	check(state.buy_upgrade("kipas"), "beli Kipas Rp 25rb")
	check(state.max_patience() == 50.0, "sabar jadi 50 dtk dengan Kipas")
	check(state.buy_upgrade("kompor2"), "beli Kompor 2 Rp 50rb")
	check(state.cook_slots() == 2, "2 tungku masak sekaligus")

	# 7. Tutup hari: laporan keluar, hari berikutnya mulai.
	var report := state.close_day()
	check(state.phase == "laporan", "fase laporan setelah tutup")
	check(int(report["served"]) >= 1, "laporan mencatat pelanggan dilayani")
	check(int(report["profit"]) != 0, "laporan mencatat untung/rugi")
	state.next_day()
	check(state.day == 2 and state.phase == "pasar", "hari ke-2 mulai di pasar")

	if _fails == 0:
		print("TEST LULUS (semua cek ok)")
		quit(0)
	else:
		print("TEST GAGAL (%d cek gagal)" % _fails)
		quit(1)
