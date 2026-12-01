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

	# 8. Mati listrik: sabar turun 5 dtk, bonus kipas hilang.
	var st2 := WartegState.new(999)
	st2.start_day()
	st2.money = 200000
	check(st2.buy_upgrade("kipas"), "event: beli Kipas dulu")
	check(st2.max_patience() == 50.0, "event: sabar 50 dtk dengan Kipas")
	var c3 := st2.spawn_customer_forced("tetangga", "tempe")
	var pat_before := float(c3["patience"])
	st2.trigger_power_out()
	check(st2.power_out, "event: mati listrik aktif")
	check(st2.max_patience() == 35.0, "event: sabar 35 dtk saat mati listrik (50-10-5)")
	check(float(c3["patience"]) == pat_before - 5.0, "event: pelanggan lama sabar -5 dtk")

	# 9. Nyutang: pelanggan ke-20 bayar besok, utang tercatat & ditagih.
	var st3 := WartegState.new(7)
	st3.start_day()
	st3.phase = "layani"
	st3.stock["tempe"] = 3
	st3._next_customer_id = 20
	var money3 := st3.money
	var c4 := st3.spawn_customer_forced("tetangga", "tempe")
	check(st3.serve_customer(c4), "event: layani pelanggan ke-20")
	check(st3.money == money3, "event: pelanggan nyutang — uang belum masuk")
	check(st3.debts.size() == 1 and int(st3.debts[0]["due_day"]) == st3.day + 1, "event: utang tercatat jatuh tempo besok")
	st3.next_day()
	check(st3.debts.is_empty(), "event: utang diselesaikan keesokan hari")
	check(st3.money == money3 or st3.money == money3 + 5000, "event: utang dibayar (+5000) atau hangus (tetap)")

	# 10. Saingan: papan nama L2 mengusir saingan.
	var st4 := WartegState.new(11)
	st4.start_day()
	st4.rival_active = true
	st4.money = 200000
	check(st4.buy_upgrade("papan2"), "event: beli Papan Nama L2")
	check(not st4.rival_active, "event: saingan pergi setelah papan L2")

	# 11. Lebaran: hari 27-29 katering banjir (porsi x2), hari 30-32 tutup.
	var st5 := WartegState.new(21)
	st5.day = 27
	st5.start_day()
	check(int(st5.catering["portions"]) in [16, 20, 30], "event: katering banjir Lebaran porsi x2 (%d)" % int(st5.catering["portions"]))
	st5.day = 30
	st5.start_day()
	check(st5.phase == "laporan", "event: Lebaran hari 30 — warteg tutup")
	check(bool(st5._last_report.get("lebaran_closed", false)), "event: laporan Lebaran tercatat")

	# 12. Save/muat konsisten.
	var st6 := WartegState.new(31)
	st6.start_day()
	st6.day = 5
	st6.money = 123456
	st6.rep = 4.2
	st6.ingredients["beras"] = 7
	st6.stock["ayam"] = 3
	st6.upgrades_owned["kipas"] = true
	st6.rival_active = true
	check(WartegSave.save(st6, true, true), "save: tulis user://save.json")
	var loaded := WartegSave.load_dict()
	check(not loaded.is_empty() and int(loaded.get("day", 0)) == 5, "save: hari 5 terbaca kembali")
	var st7 := WartegState.new(32)
	WartegSave.apply_to_state(loaded, st7)
	check(st7.day == 5 and st7.money == 123456 and st7.rep == 4.2, "save: hari/uang/reputasi sama setelah muat")
	check(int(st7.ingredients["beras"]) == 7 and int(st7.stock["ayam"]) == 3, "save: stok bahan & masakan sama")
	check(bool(st7.upgrades_owned.get("kipas", false)) and st7.rival_active, "save: upgrade & saingan sama")
	check(bool(loaded.get("ads_removed", false)) and bool(loaded.get("muted", false)), "save: hapus-iklan & mute tersimpan")
	# Bersihkan file save test supaya game/shot mulai segar.
	var da := DirAccess.open("user://")
	if da != null:
		da.remove("save.json")
	check(not WartegSave.has_save(), "save: file save test dibersihkan")

	# 13. Hadiah iklan benar-benar masuk ke state.
	var st8 := WartegState.new(41)
	st8.start_day()
	st8.phase = "masak"
	var beras0 := int(st8.ingredients["beras"])
	check(st8.apply_ad_reward("bahan") != "", "iklan: hadiah bahan diterima")
	check(int(st8.ingredients["beras"]) == beras0 + 5, "iklan: +5 beras masuk ke stok bahan")
	st8.apply_ad_reward("cepat")
	check(st8.cook_boost_days == 1, "iklan: masak cepat aktif 1 hari")
	st8.ingredients["tempe"] = 5
	st8.ingredients["minyak"] = 5
	check(st8.start_cook("tempe"), "iklan: masak tempe dengan boost")
	check(float(st8.cook_jobs[0]["left"]) == 5.0, "iklan: waktu masak tempe 10 -> 5 dtk")
	st8.phase = "layani"
	st8.omzet = 50000
	st8.money = 100000
	st8.catering["finished"] = true  # supaya tidak kena denda katering di cek ini
	st8.apply_ad_reward("omzet")
	var rep8 := st8.close_day()
	check(int(rep8["ad_bonus"]) == 50000 and st8.money == 150000, "iklan: omzet dobel +Rp 50.000 saat tutup")

	# 14. Modul iklan & suara: flag hapus-iklan, 5 bunyi prosedural.
	var ads := WartegAds.new()
	check(ads.can_show() and not ads.is_removed(), "iklan: tombol tampil sebelum hapus-iklan")
	ads.remove_ads()
	check(ads.is_removed() and not ads.can_show(), "iklan: hapus-iklan mematikan tombol")
	check(not ads.is_admob_ready(), "iklan: AdMob belum siap (tanpa akun/ID Bos)")
	var sfx := WartegSfx.new()
	# (Tanpa add_child: di _initialize SceneTree, node belum masuk tree,
	# jadi _ready tidak jalan — bunyi dites lewat _init + play yang aman.)
	sfx.play("cook")
	sfx.play("coin")
	sfx.play("bell")
	sfx.play("click")
	sfx.play("angry")
	check(sfx._streams.size() == 5, "suara: 5 efek prosedural dibuat tanpa error")
	var wav: AudioStreamWAV = sfx._streams["coin"]
	check(wav.get_length() > 0.1 and wav.mix_rate == 22050, "suara: WAV koin valid (%.2f dtk, 22050 Hz)" % wav.get_length())
	sfx.set_muted(true)
	check(sfx.muted, "suara: mute aktif")

	if _fails == 0:
		print("TEST LULUS (semua cek ok)")
		quit(0)
	else:
		print("TEST GAGAL (%d cek gagal)" % _fails)
		quit(1)
