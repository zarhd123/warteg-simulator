# Warteg Simulator — layar utama Godot (portrait 720x1280).
# Satu layar: atas = hari/jam/omzet/stok, tengah = dapur + etalase + pelanggan,
# bawah = Tonton Iklan / Upgrade / Tutup Toko. Panel pasar & laporan overlay.
# Visual memakai sprite chibi Bagian 1 (godot/assets/): background interior,
# papan nama, kipas, TV, etalase, bos, ikon menu, dan sprite pelanggan.
# Event, save, suara prosedural, dan iklan reward simulasi (lihat ads.gd).
extends Control

var state: WartegState
var _sfx: WartegSfx
var _ads := WartegAds.new()
var _hud_day: Label
var _hud_clock: Label
var _hud_money: Label
var _hud_rep: Label
var _hud_phase: Label
var _mute_button: Button
var _bg_tex: TextureRect
var _bg_interior: Texture2D
var _bg_exterior: Texture2D
var _bg_is_exterior := false
var _stock_labels := {}
var _event_label: Label
var _event_panel: PanelContainer
var _mid_panel: PanelContainer
var _kipas_tex: TextureRect
var _tv_tex: TextureRect
var _market_panel: PanelContainer
var _market_rows := {}
var _market_hint: Label
var _menu_buttons := {}
var _job_bars: Array[ProgressBar] = []
var _job_labels: Array[Label] = []
var _customer_box: HBoxContainer
var _customer_sig := ""
var _customer_bars := {}
var _toast_label: Label
var _toast_time := 0.0
var _report_overlay: PanelContainer
var _report_body: Label
var _upgrade_panel: PanelContainer
var _upgrade_buttons := {}
var _ad_button: Button
var _ad_overlay: PanelContainer
var _ad_label: Label
var _ad_timer := 0.0
var _ad_showing := false
var _ad_reward_panel: PanelContainer
var _prev_angry := 0
var _prev_customer_count := 0

func _ready() -> void:
	state = WartegState.new(12345)
	# Muat save bila ada (hari, uang, reputasi, upgrade, stok, utang, iklan).
	if WartegSave.has_save():
		var data := WartegSave.load_dict()
		if not data.is_empty():
			WartegSave.apply_to_state(data, state)
			_ads.ads_removed = bool(data.get("ads_removed", false))
			_muted = bool(data.get("muted", false))
	state.start_day()
	_sfx = WartegSfx.new()
	_sfx.muted = _muted
	add_child(_sfx)
	_build_ui()
	_update_all()
	# Save dimuat di hari Lebaran (tutup): laporan langsung tampil.
	if state.phase == "laporan":
		_show_report(state.close_day())

var _muted := false

func _save_game() -> void:
	WartegSave.save(state, _ads.ads_removed, _muted)

# ---------- helpers gaya ----------

func _flat(bg: Color, radius: int = 12, border: Color = Color(0, 0, 0, 0), border_w: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	if border_w > 0:
		sb.set_border_width_all(border_w)
		sb.border_color = border
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb

func _style_button(b: Button, bg: Color, fg: Color) -> void:
	b.add_theme_stylebox_override("normal", _flat(bg, 12, WartegData.COL_INK, 2))
	b.add_theme_stylebox_override("hover", _flat(bg.lightened(0.15), 12, WartegData.COL_INK, 2))
	b.add_theme_stylebox_override("pressed", _flat(bg.darkened(0.15), 12, WartegData.COL_INK, 2))
	b.add_theme_stylebox_override("disabled", _flat(Color(0.85, 0.85, 0.85), 12, WartegData.COL_INK, 2))
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	b.add_theme_color_override("font_disabled_color", Color(0.5, 0.5, 0.5))
	b.add_theme_font_size_override("font_size", 20)

func _label(text: String, size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l

func _panel(bg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _flat(bg, 12, WartegData.COL_TEAK, 2))
	return p

# ---------- bangun UI ----------

func _build_ui() -> void:
	# Background gambar (sprite Bagian 1) di belakang semua panel — TANPA veil
	# krem di atasnya, supaya interior/eksterior benar-benar terlihat. Panel
	# dibuat translusen sebagai gantinya (lihat pemakaian _panel di bawah).
	_bg_interior = load("res://assets/backgrounds/interior.png")
	_bg_exterior = load("res://assets/backgrounds/exterior.png")
	_bg_tex = TextureRect.new()
	_bg_tex.texture = _bg_interior
	_bg_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(_bg_tex)

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	# Bar atas: hari / jam / omzet / reputasi.
	var top := _panel(Color(WartegData.COL_INK, 0.92))
	root.add_child(top)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 16)
	top.add_child(top_row)
	_hud_day = _label("Hari 1 — Senin", 18, Color.WHITE)
	_hud_clock = _label("06:00", 18, Color.WHITE)
	_hud_money = _label("Rp 100.000", 18, WartegData.COL_SIGN_YELLOW)
	_hud_rep = _label("★★★☆☆ (3.0)", 18, WartegData.COL_SIGN_YELLOW)
	_hud_phase = _label("PASAR PAGI", 18, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	_hud_phase.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mute_button = Button.new()
	_mute_button.text = "🔇" if _muted else "🔊"
	_mute_button.custom_minimum_size = Vector2(48, 36)
	_style_button(_mute_button, WartegData.COL_TEAK, Color.WHITE)
	_mute_button.pressed.connect(_on_mute_pressed)
	top_row.add_child(_hud_day)
	top_row.add_child(_hud_clock)
	top_row.add_child(_hud_money)
	top_row.add_child(_hud_rep)
	top_row.add_child(_hud_phase)
	top_row.add_child(_mute_button)

	# Bar stok (5 bahan utama seperti mock).
	var stock := _panel(Color(1, 1, 1, 0.85))
	root.add_child(stock)
	var stock_row := HBoxContainer.new()
	stock_row.add_theme_constant_override("separation", 8)
	stock.add_child(stock_row)
	for key in ["rames", "ayam", "tempe", "asem", "minyak"]:
		var lab := _label("", 18, WartegData.COL_INK, HORIZONTAL_ALIGNMENT_CENTER)
		lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stock_row.add_child(lab)
		_stock_labels[key] = lab

	# Banner event.
	var ev := _panel(Color(WartegData.COL_SIGN_YELLOW, 0.92))
	_event_panel = ev
	root.add_child(ev)
	_event_label = _label("Cuaca cerah — hari biasa.", 18, WartegData.COL_INK, HORIZONTAL_ALIGNMENT_CENTER)
	ev.add_child(_event_label)

	# Tengah: plang, dapur, etalase, pelanggan.
	var mid := _panel(Color(1, 0.98, 0.94, 0.82))
	_mid_panel = mid
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(mid)
	var mid_box := VBoxContainer.new()
	mid_box.add_theme_constant_override("separation", 8)
	mid.add_child(mid_box)

	var sign := _panel(Color(WartegData.COL_INK, 0.92))
	var sign_lab := _label("WARTEG SIMULATOR", 26, WartegData.COL_SIGN_YELLOW, HORIZONTAL_ALIGNMENT_CENTER)
	sign.add_child(sign_lab)
	mid_box.add_child(sign)
	var sign_sub := _label("Nasi Rames 10rb • Ayam Goreng 13rb • Es Teh 4rb", 16, WartegData.COL_INK, HORIZONTAL_ALIGNMENT_CENTER)
	mid_box.add_child(sign_sub)

	# Baris kecil: papan nama + TV + bos. Kipas & etalase TIDAK di sini —
	# keduanya sudah ada di gambar background interior (duplikasi dihapus).
	# TV meredup saat mati listrik.
	var furn_row := HBoxContainer.new()
	furn_row.add_theme_constant_override("separation", 16)
	furn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mid_box.add_child(furn_row)
	var papan := TextureRect.new()
	papan.texture = load("res://assets/furniture/papan_nama.png")
	papan.custom_minimum_size = Vector2(110, 97)
	papan.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	papan.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	furn_row.add_child(papan)
	_tv_tex = TextureRect.new()
	_tv_tex.texture = load("res://assets/furniture/tv.png")
	_tv_tex.custom_minimum_size = Vector2(88, 74)
	_tv_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tv_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	furn_row.add_child(_tv_tex)
	var bos := TextureRect.new()
	bos.texture = load("res://assets/characters/bos.png")
	bos.custom_minimum_size = Vector2(50, 90)
	bos.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bos.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	furn_row.add_child(bos)

	mid_box.add_child(_label("🍳 DAPUR — klik menu di etalase untuk memasak", 20, WartegData.COL_TEAK))
	var job_row := HBoxContainer.new()
	job_row.add_theme_constant_override("separation", 8)
	mid_box.add_child(job_row)
	for i in range(2):
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var jl := _label("Kompor %d: kosong" % (i + 1), 16, WartegData.COL_INK, HORIZONTAL_ALIGNMENT_CENTER)
		var jb := ProgressBar.new()
		jb.min_value = 0
		jb.max_value = 1
		jb.value = 0
		jb.show_percentage = false
		jb.custom_minimum_size = Vector2(0, 18)
		cell.add_child(jl)
		cell.add_child(jb)
		job_row.add_child(cell)
		_job_labels.append(jl)
		_job_bars.append(jb)

	mid_box.add_child(_label("🍽 ETALASE — stok masakan", 20, WartegData.COL_TEAK))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 6)
	mid_box.add_child(grid)
	for m in WartegData.MENUS:
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var icon := TextureRect.new()
		icon.texture = load(String(WartegData.MENU_ICONS[m["id"]]))
		icon.custom_minimum_size = Vector2(0, 46)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cell.add_child(icon)
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 66)
		_style_button(b, Color(1, 1, 1, 0.92), WartegData.COL_INK)
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(_on_menu_pressed.bind(String(m["id"])))
		cell.add_child(b)
		grid.add_child(cell)
		_menu_buttons[m["id"]] = b

	mid_box.add_child(_label("🧑‍🤝‍🧑 PELANGGAN — klik untuk sajikan pesanannya", 20, WartegData.COL_TEAK))
	_customer_box = HBoxContainer.new()
	_customer_box.add_theme_constant_override("separation", 8)
	_customer_box.alignment = BoxContainer.ALIGNMENT_CENTER
	mid_box.add_child(_customer_box)

	_toast_label = _label("", 18, WartegData.COL_CORAL, HORIZONTAL_ALIGNMENT_CENTER)
	mid_box.add_child(_toast_label)

	# Bar bawah: Tonton Iklan / Upgrade / Tutup Toko.
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 8)
	root.add_child(bottom)
	var btn_ad := Button.new()
	btn_ad.text = "▶ Tonton Iklan"
	btn_ad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_ad.custom_minimum_size = Vector2(0, 64)
	_style_button(btn_ad, WartegData.COL_TEAL, Color.WHITE)
	btn_ad.pressed.connect(_on_ad_pressed)
	_ad_button = btn_ad
	bottom.add_child(btn_ad)
	var btn_up := Button.new()
	btn_up.text = "🛠 Upgrade"
	btn_up.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_up.custom_minimum_size = Vector2(0, 64)
	_style_button(btn_up, WartegData.COL_SIGN_YELLOW, WartegData.COL_INK)
	btn_up.pressed.connect(_on_upgrade_pressed)
	bottom.add_child(btn_up)
	var btn_close := Button.new()
	btn_close.text = "🏪 Tutup Toko"
	btn_close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_close.custom_minimum_size = Vector2(0, 64)
	_style_button(btn_close, WartegData.COL_CORAL, Color.WHITE)
	btn_close.pressed.connect(_on_close_pressed)
	bottom.add_child(btn_close)

	_build_market_panel()
	_build_report_overlay()
	_build_upgrade_panel()
	_build_ad_overlay()
	_build_ad_reward_panel()

func _build_ad_overlay() -> void:
	# Layar "iklan" simulasi singkat (3 detik) — pengganti AdMob sementara.
	_ad_overlay = _panel(WartegData.COL_INK)
	_ad_overlay.set_anchors_preset(Control.PRESET_CENTER)
	_ad_overlay.offset_left = -300
	_ad_overlay.offset_right = 300
	_ad_overlay.offset_top = -260
	_ad_overlay.offset_bottom = 260
	_ad_overlay.visible = false
	add_child(_ad_overlay)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_ad_overlay.add_child(box)
	box.add_child(_label("📺 IKLAN (simulasi)", 26, WartegData.COL_SIGN_YELLOW, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_label("Warung Kopi Pak Slamet — ngopi dulu, Bos!\n(Kalau AdMob sudah disambung, iklan asli muncul di sini.)", 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	_ad_label = _label("", 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(_ad_label)

func _build_ad_reward_panel() -> void:
	_ad_reward_panel = _panel(Color(1, 1, 1, 0.96))
	_ad_reward_panel.set_anchors_preset(Control.PRESET_CENTER)
	_ad_reward_panel.offset_left = -300
	_ad_reward_panel.offset_right = 300
	_ad_reward_panel.offset_top = -320
	_ad_reward_panel.offset_bottom = 320
	_ad_reward_panel.visible = false
	add_child(_ad_reward_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_ad_reward_panel.add_child(box)
	box.add_child(_label("🎁 PILIH HADIAHMU", 26, WartegData.COL_TEAK, HORIZONTAL_ALIGNMENT_CENTER))
	for r in WartegAds.REWARDS:
		var b := Button.new()
		b.text = "%s\n%s" % [r["name"], r["desc"]]
		b.custom_minimum_size = Vector2(0, 64)
		_style_button(b, WartegData.COL_TEAL, Color.WHITE)
		b.pressed.connect(_on_ad_reward_pressed.bind(String(r["id"])))
		box.add_child(b)
	var remove_btn := Button.new()
	remove_btn.text = "🚫 Hapus Iklan Selamanya — %s (sekali bayar)" % WartegData.rupiah(WartegData.AD_REMOVE_PRICE)
	remove_btn.custom_minimum_size = Vector2(0, 64)
	_style_button(remove_btn, WartegData.COL_CORAL, Color.WHITE)
	remove_btn.pressed.connect(_on_remove_ads_pressed)
	box.add_child(remove_btn)
	var cancel_btn := Button.new()
	cancel_btn.text = "Nanti Saja"
	cancel_btn.custom_minimum_size = Vector2(0, 56)
	_style_button(cancel_btn, WartegData.COL_SIGN_YELLOW, WartegData.COL_INK)
	cancel_btn.pressed.connect(func() -> void: _ad_reward_panel.visible = false)
	box.add_child(cancel_btn)

func _build_market_panel() -> void:
	_market_panel = _panel(Color(1, 1, 1, 0.88))
	_market_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_market_panel.offset_left = 16
	_market_panel.offset_top = 170
	_market_panel.offset_right = -16
	_market_panel.offset_bottom = -100
	add_child(_market_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_market_panel.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	scroll.add_child(box)
	box.add_child(_label("🛒 PASAR PAGI — belanja bahan", 24, WartegData.COL_TEAK))
	_market_hint = _label("", 18, WartegData.COL_INK)
	box.add_child(_market_hint)
	for g in WartegData.INGREDIENTS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var name_lab := _label(String(g["name"]), 20, WartegData.COL_INK)
		name_lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var price_lab := _label("", 20, WartegData.COL_INK)
		var own_lab := _label("", 20, WartegData.COL_INK)
		var b1 := Button.new()
		b1.text = "+1"
		_style_button(b1, WartegData.COL_TEAL, Color.WHITE)
		b1.pressed.connect(_on_buy_pressed.bind(String(g["id"]), 1))
		var b5 := Button.new()
		b5.text = "+5"
		_style_button(b5, WartegData.COL_TEAL, Color.WHITE)
		b5.pressed.connect(_on_buy_pressed.bind(String(g["id"]), 5))
		row.add_child(name_lab)
		row.add_child(price_lab)
		row.add_child(own_lab)
		row.add_child(b1)
		row.add_child(b5)
		box.add_child(row)
		_market_rows[g["id"]] = {"price": price_lab, "own": own_lab}
	box.add_child(_label("Harga naik-turun ±20% tiap hari. Bahan sisa tersimpan untuk besok.", 16, WartegData.COL_INK))
	var open_btn := Button.new()
	open_btn.text = "🔥 Buka Warteg — Mulai Masak"
	open_btn.custom_minimum_size = Vector2(0, 64)
	_style_button(open_btn, WartegData.COL_CORAL, Color.WHITE)
	open_btn.pressed.connect(_on_open_pressed)
	box.add_child(open_btn)

func _build_report_overlay() -> void:
	_report_overlay = _panel(Color(1, 1, 1, 0.96))
	_report_overlay.set_anchors_preset(Control.PRESET_CENTER)
	_report_overlay.offset_left = -320
	_report_overlay.offset_right = 320
	_report_overlay.offset_top = -420
	_report_overlay.offset_bottom = 420
	_report_overlay.visible = false
	add_child(_report_overlay)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_report_overlay.add_child(box)
	box.add_child(_label("📋 LAPORAN TUTUP TOKO", 26, WartegData.COL_TEAK, HORIZONTAL_ALIGNMENT_CENTER))
	_report_body = _label("", 20, WartegData.COL_INK)
	_report_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_report_body)
	var next_btn := Button.new()
	next_btn.text = "Hari Berikutnya →"
	next_btn.custom_minimum_size = Vector2(0, 64)
	_style_button(next_btn, WartegData.COL_TEAL, Color.WHITE)
	next_btn.pressed.connect(_on_next_day_pressed)
	box.add_child(next_btn)

func _build_upgrade_panel() -> void:
	_upgrade_panel = _panel(Color(1, 1, 1, 0.96))
	_upgrade_panel.set_anchors_preset(Control.PRESET_CENTER)
	_upgrade_panel.offset_left = -300
	_upgrade_panel.offset_right = 300
	_upgrade_panel.offset_top = -320
	_upgrade_panel.offset_bottom = 320
	_upgrade_panel.visible = false
	add_child(_upgrade_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_upgrade_panel.add_child(box)
	box.add_child(_label("🛠 UPGRADE WARTEG", 26, WartegData.COL_TEAK, HORIZONTAL_ALIGNMENT_CENTER))
	for u in WartegData.UPGRADES:
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 64)
		_style_button(b, WartegData.COL_SIGN_YELLOW, WartegData.COL_INK)
		b.pressed.connect(_on_upgrade_buy_pressed.bind(String(u["id"])))
		box.add_child(b)
		_upgrade_buttons[u["id"]] = b
	var close_btn := Button.new()
	close_btn.text = "Tutup"
	close_btn.custom_minimum_size = Vector2(0, 56)
	_style_button(close_btn, WartegData.COL_TEAL, Color.WHITE)
	close_btn.pressed.connect(func() -> void: _upgrade_panel.visible = false)
	box.add_child(close_btn)

# ---------- aksi ----------

func _toast(msg: String) -> void:
	_toast_label.text = msg
	_toast_time = 3.0

func _on_buy_pressed(ing_id: String, qty: int) -> void:
	if state.buy_ingredient(ing_id, qty):
		_sfx.play("click")
		_update_all()
	else:
		_toast("Uang tidak cukup!")
		# Toast ada di panel tengah (tersembunyi saat pasar) — tampilkan juga di hint pasar.
		_market_hint.text = "Uang tidak cukup!"

func _on_open_pressed() -> void:
	if state.open_shop():
		_market_panel.visible = false
		_toast("Warteg buka! Masak dulu sebelum pelanggan datang.")
		_update_all()

func _on_menu_pressed(menu_id: String) -> void:
	if state.start_cook(menu_id):
		_sfx.play("cook")
		_update_all()
	else:
		var menu := WartegData.menu_by_id(menu_id)
		var need := ""
		for k in menu["needs"]:
			need += "%s x%d " % [WartegData.ingredient_by_id(k)["name"], int(menu["needs"][k])]
		_toast("Tidak bisa masak %s — butuh: %s" % [menu["name"], need])

func _on_customer_pressed(customer: Dictionary) -> void:
	if state.serve_customer(customer):
		_sfx.play("coin")
		if int(customer["id"]) % 20 == 0:
			_toast("Pelanggan nyutang — bayar besok!")
		else:
			_toast("Melayani! +%s" % WartegData.rupiah(int(WartegData.menu_by_id(String(customer["menu_id"]))["price"])))
		_update_all()
	else:
		_toast("Stok %s habis — masak dulu!" % WartegData.menu_by_id(String(customer["menu_id"]))["name"])

func _on_mute_pressed() -> void:
	_muted = not _muted
	_sfx.set_muted(_muted)
	_mute_button.text = "🔇" if _muted else "🔊"
	_save_game()

func _on_ad_pressed() -> void:
	if not _ads.can_show():
		_toast("Iklan sudah dihapus — nikmati warteg tanpa iklan!")
		return
	_sfx.play("click")
	# Iklan reward simulasi: layar iklan 3 detik, lalu pilih hadiah.
	_ad_showing = true
	_ad_timer = 3.0
	_ad_overlay.visible = true
	_update_all()

func _on_ad_reward_pressed(reward_id: String) -> void:
	_ad_reward_panel.visible = false
	var msg := state.apply_ad_reward(reward_id)
	_sfx.play("coin")
	_toast("🎁 " + msg)
	_save_game()
	_update_all()

func _on_remove_ads_pressed() -> void:
	if state.money < WartegData.AD_REMOVE_PRICE:
		_toast("Uang tidak cukup untuk hapus iklan (%s)!" % WartegData.rupiah(WartegData.AD_REMOVE_PRICE))
		return
	state.money -= WartegData.AD_REMOVE_PRICE
	_ads.remove_ads()
	_ad_reward_panel.visible = false
	_sfx.play("coin")
	_toast("Iklan dihapus selamanya. Terima kasih, Bos!")
	_save_game()
	_update_all()

func _on_upgrade_pressed() -> void:
	_upgrade_panel.visible = not _upgrade_panel.visible
	_update_all()

func _on_upgrade_buy_pressed(up_id: String) -> void:
	if state.buy_upgrade(up_id):
		_sfx.play("coin")
		_toast("Upgrade dibeli!")
		_save_game()
		_update_all()
	else:
		_toast("Uang tidak cukup / sudah dibeli.")

func _on_close_pressed() -> void:
	if state.phase == "pasar":
		_toast("Belanja dulu, lalu buka warteg.")
		return
	if state.phase == "laporan":
		return
	var rep := state.close_day()
	_show_report(rep)
	_save_game()
	_update_all()

func _on_next_day_pressed() -> void:
	_report_overlay.visible = false
	state.next_day()
	_market_panel.visible = true
	_save_game()
	# Lebaran: hari tutup — laporan langsung tampil.
	if state.phase == "laporan":
		_show_report(state.close_day())
	_update_all()

func _show_report(rep: Dictionary) -> void:
	var lines := []
	lines.append("Hari %d selesai." % int(rep["day"]))
	lines.append("Omzet: %s" % WartegData.rupiah(int(rep["omzet"])))
	lines.append("Tips: %s" % WartegData.rupiah(int(rep["tips"])))
	lines.append("Katering: %s (%d/%d porsi%s)" % [WartegData.rupiah(int(rep["catering"])), int(rep["catering_done"]), int(rep["catering_portions"]), " selesai" if bool(rep["catering_finished"]) else ""])
	lines.append("Belanja bahan: -%s" % WartegData.rupiah(int(rep["spent"])))
	if int(rep["fines"]) > 0:
		lines.append("Denda katering: -%s" % WartegData.rupiah(int(rep["fines"])))
	if int(rep.get("debt_collected", 0)) > 0:
		lines.append("Utang kemarin dibayar: +%s" % WartegData.rupiah(int(rep["debt_collected"])))
	if int(rep.get("debt_lost", 0)) > 0:
		lines.append("Utang hangus (tidak bayar): -%s" % WartegData.rupiah(int(rep["debt_lost"])))
	if int(rep.get("debt_pending", 0)) > 0:
		lines.append("Masih nyutang (bayar besok): %s" % WartegData.rupiah(int(rep["debt_pending"])))
	if int(rep.get("ad_bonus", 0)) > 0:
		lines.append("Bonus iklan (omzet dobel): +%s" % WartegData.rupiah(int(rep["ad_bonus"])))
	if bool(rep.get("lebaran_closed", false)):
		lines.append("Lebaran — warteg tutup, selamat Idul Fitri!")
	lines.append("UNTUNG: %s" % WartegData.rupiah(int(rep["profit"])))
	lines.append("DILAYANI: %d pelanggan, MARAH: %d" % [int(rep["served"]), int(rep["angry"])])
	lines.append("Reputasi: %.1f / 5.0 — Uang: %s" % [float(rep["rep"]), WartegData.rupiah(int(rep["money"]))])
	_report_body.text = "\n".join(lines)
	_report_overlay.visible = true

# ---------- update ----------

func _stars(rep: float) -> String:
	var full := int(round(rep))
	var s := ""
	for i in range(5):
		s += "★" if i < full else "☆"
	return s

func _mood_face(c: Dictionary) -> String:
	var frac := float(c["patience"]) / maxf(float(c["max_patience"]), 1.0)
	if frac > 0.6:
		return ":-)"
	if frac > 0.3:
		return ":-|"
	return ":-("

func _mood_color(c: Dictionary) -> Color:
	var frac := float(c["patience"]) / maxf(float(c["max_patience"]), 1.0)
	if frac > 0.6:
		return Color("#2e9e5b")
	if frac > 0.3:
		return Color("#d9a404")
	return Color("#c0392b")

func _update_upgrades() -> void:
	for u in WartegData.UPGRADES:
		var b: Button = _upgrade_buttons[u["id"]]
		var owned := bool(state.upgrades_owned.get(u["id"], false))
		b.disabled = owned or state.money < int(u["price"])
		b.text = "%s — %s\n%s%s" % [u["name"], WartegData.rupiah(int(u["price"])), u["desc"], " (DIBELI)" if owned else ""]

func _update_all() -> void:
	_update_hud()
	_update_menus()
	_update_cook_jobs()
	_rebuild_customers()
	_update_market()
	_update_upgrades()

func _update_hud() -> void:
	# Background ikut fase: eksterior jalanan saat pasar pagi, interior saat masak/layani.
	var want_exterior := state.phase == "pasar"
	if want_exterior != _bg_is_exterior:
		_bg_is_exterior = want_exterior
		_bg_tex.texture = _bg_exterior if want_exterior else _bg_interior
	var wd: String = WartegData.WEEKDAYS[(state.day - 1) % 7]
	_hud_day.text = "Hari %d — %s" % [state.day, wd]
	var h := int(state.hour)
	var m := int((state.hour - h) * 60.0)
	_hud_clock.text = "%02d:%02d" % [h, m]
	_hud_money.text = WartegData.rupiah(state.money)
	_hud_rep.text = "%s (%.1f)" % [_stars(state.rep), state.rep]
	var ph := state.phase
	if ph == "pasar":
		_hud_phase.text = "PASAR PAGI"
	elif ph == "masak":
		_hud_phase.text = "MASAK — %.0f dtk" % state.prep_left
	elif ph == "layani":
		var w := state.wave_name()
		_hud_phase.text = "MELAYANI — " + (w.split(" — ")[0] if w != "" else "Siang")
	else:
		_hud_phase.text = "TUTUP"
	_event_label.text = state.event_today if state.event_today != "" else "Cuaca cerah — hari biasa."
	# Banner merah bila ada event buruk (mati listrik / saingan), kuning bila biasa.
	var bad_event := state.events_today.has("mati_listrik") or state.events_today.has("saingan")
	_event_panel.add_theme_stylebox_override("panel", _flat(Color(WartegData.COL_CORAL, 0.92) if bad_event else Color(WartegData.COL_SIGN_YELLOW, 0.92), 12, WartegData.COL_TEAK, 2))
	if bad_event:
		_event_label.add_theme_color_override("font_color", Color.WHITE)
	else:
		_event_label.add_theme_color_override("font_color", WartegData.COL_INK)
	# TV mati (redup) saat mati listrik. Kipas sprite sudah tidak dipakai
	# (kipas dinding sudah ada di gambar interior) — guard null bila ada.
	var dim := Color(0.35, 0.35, 0.35) if state.power_out else Color.WHITE
	if _kipas_tex != null:
		_kipas_tex.modulate = dim
	_tv_tex.modulate = dim
	_ad_button.visible = _ads.can_show()
	# Panel tengah dibuat tak-terlihat saat pasar (panel pasar menutupinya;
	# kalau tetap tergambar, isinya membayang lewat panel pasar yang translusen).
	# Pakai modulate, bukan visible=false, supaya layout tidak kolaps dan
	# tombol bawah tetap di tempatnya.
	_mid_panel.modulate = Color(1, 1, 1, 0.0) if state.phase == "pasar" else Color.WHITE
	var stock_map := {"rames": "Nasi", "ayam": "Ayam", "tempe": "Tempe", "asem": "Asem", "minyak": "Minyak"}
	for key in stock_map:
		var val := 0
		if key == "minyak":
			val = int(state.ingredients.get("minyak", 0))
		else:
			val = int(state.stock.get(key, 0))
		(_stock_labels[key] as Label).text = "%s\n%d" % [stock_map[key], val]
	_market_panel.visible = state.phase == "pasar" and not _report_overlay.visible

func _update_market() -> void:
	_market_hint.text = "Uangmu: %s. Harga hari ini (naik-turun ±20%%)." % WartegData.rupiah(state.money)
	for g in WartegData.INGREDIENTS:
		var row: Dictionary = _market_rows[g["id"]]
		(row["price"] as Label).text = WartegData.rupiah(state.market_price(String(g["id"])))
		(row["own"] as Label).text = "Punya: %d %s" % [int(state.ingredients.get(g["id"], 0)), String(g["unit"])]

func _update_menus() -> void:
	for m in WartegData.MENUS:
		var b: Button = _menu_buttons[m["id"]]
		var can := state.can_cook(String(m["id"]))
		b.disabled = not can
		b.text = "%s\n%s • %d dtk\nStok: %d" % [m["short"], WartegData.rupiah(int(m["price"])), int(m["cook_time"]), int(state.stock.get(m["id"], 0))]

func _update_cook_jobs() -> void:
	for i in range(2):
		if i < state.cook_jobs.size():
			var job: Dictionary = state.cook_jobs[i]
			var menu := WartegData.menu_by_id(String(job["menu_id"]))
			(_job_labels[i] as Label).text = "Kompor %d: %s" % [i + 1, menu["name"]]
			(_job_bars[i] as ProgressBar).value = 1.0 - float(job["left"]) / maxf(float(job["total"]), 0.01)
		else:
			(_job_labels[i] as Label).text = "Kompor %d: kosong" % (i + 1)
			(_job_bars[i] as ProgressBar).value = 0.0

func _customer_signature() -> String:
	var parts: Array[String] = []
	for c in state.customers:
		parts.append(str(int(c["id"])))
	return ",".join(parts)

func _rebuild_customers() -> void:
	var sig := _customer_signature()
	if sig == _customer_sig:
		return
	_customer_sig = sig
	for child in _customer_box.get_children():
		child.queue_free()
	_customer_bars.clear()
	for c in state.customers:
		var cell := VBoxContainer.new()
		cell.custom_minimum_size = Vector2(150, 0)
		var sprite := TextureRect.new()
		sprite.texture = load(String(WartegData.CUSTOMER_SPRITES.get(String(c["type"]), "res://assets/characters/tetangga.png")))
		sprite.custom_minimum_size = Vector2(150, 104)
		sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cell.add_child(sprite)
		var b := Button.new()
		b.custom_minimum_size = Vector2(150, 76)
		_style_button(b, Color(1, 1, 1, 0.92), WartegData.COL_INK)
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(_on_customer_pressed.bind(c))
		cell.add_child(b)
		var bar := ProgressBar.new()
		bar.min_value = 0
		bar.max_value = 1
		bar.value = 1
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 14)
		cell.add_child(bar)
		_customer_box.add_child(cell)
		_customer_bars[int(c["id"])] = {"button": b, "bar": bar, "data": c}
	if state.customers.is_empty():
		var none_lab := _label("Belum ada pelanggan.", 18, WartegData.COL_INK, HORIZONTAL_ALIGNMENT_CENTER)
		_customer_box.add_child(none_lab)

func _update_customers() -> void:
	_rebuild_customers()
	for id in _customer_bars.keys():
		var ref: Dictionary = _customer_bars[id]
		var c: Dictionary = ref["data"]
		var frac := float(c["patience"]) / maxf(float(c["max_patience"]), 1.0)
		(ref["bar"] as ProgressBar).value = frac
		var menu := WartegData.menu_by_id(String(c["menu_id"]))
		var ctype: Dictionary = WartegData.CUSTOMER_TYPES[String(c["type"])]
		(ref["button"] as Button).text = "%s %s\n%s\n%s" % [_mood_face(c), String(ctype["name"]), menu["name"], "Sabar: %d dtk" % int(ceil(float(c["patience"])))]

func _process(delta: float) -> void:
	if state == null:
		return
	# Hitung mundur iklan simulasi.
	if _ad_showing:
		_ad_timer -= delta
		_ad_label.text = "Hadiahmu siap dalam %d..." % int(ceil(maxf(_ad_timer, 0.0)))
		if _ad_timer <= 0.0:
			_ad_showing = false
			_ad_overlay.visible = false
			_ad_reward_panel.visible = true
		return
	var prev_phase := state.phase
	state.tick(delta)
	if state.phase != prev_phase and state.phase == "laporan" and not _report_overlay.visible:
		_show_report(state.close_day())
		_save_game()
	# Bunyi: bel saat pelanggan baru datang, bunyi marah saat pelanggan pergi.
	if state.customers.size() > _prev_customer_count and state.phase == "layani":
		_sfx.play("bell")
	if state.angry_count > _prev_angry:
		_sfx.play("angry")
	_prev_customer_count = state.customers.size()
	_prev_angry = state.angry_count
	_update_hud()
	_update_menus()
	_update_cook_jobs()
	_update_customers()
	if _toast_time > 0.0:
		_toast_time -= delta
		if _toast_time <= 0.0:
			_toast_label.text = ""
