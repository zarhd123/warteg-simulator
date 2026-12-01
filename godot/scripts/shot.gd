# Dev-only: tangkap screenshot prototipe di bawah Xvfb.
# Jalankan: xvfb-run -a -s "-screen 0 800x1400x24" ./tools/godot --path godot/ -s res://scripts/shot.gd
# Menghasilkan res://screenshots/pasar.png dan res://screenshots/layani.png.
extends SceneTree

var _frames := 0
var _main: Control

func _initialize() -> void:
	var packed: PackedScene = load("res://main.tscn")
	_main = packed.instantiate()
	root.add_child(_main)

func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 5:
		_shot("pasar")
	elif _frames == 6:
		# Dorong ke fase layani untuk shot kedua.
		var s = _main.state
		s.money = 300000
		s.buy_upgrade("kompor2")
		s.buy_ingredient("beras", 10)
		s.buy_ingredient("ayam", 10)
		s.buy_ingredient("sayur", 10)
		s.buy_ingredient("tempe", 10)
		s.buy_ingredient("minyak", 10)
		s.buy_ingredient("teh", 10)
		s.buy_ingredient("cabai", 10)
		s.open_shop()
		s.start_cook("rames")
		s.start_cook("ayam")
		s.tick(30.0)
		s.phase = "layani"
		s.hour = 11.5
		s.spawn_customer_forced("kantoran", "rames")
		s.spawn_customer_forced("kantoran", "ayam")
		s.spawn_customer_forced("buruh", "tempe")
		# Paksa event mati listrik supaya banner event + kipas/TV redup terlihat.
		s.trigger_power_out()
		_main._update_all()
	elif _frames == 10:
		_shot("layani")
		return true
	return false

func _shot(stage_name: String) -> void:
	var img := root.get_texture().get_image()
	var path := "res://screenshots/%s.png" % stage_name
	var err := img.save_png(path)
	print("SHOT %s -> %s err=%d size=%dx%d" % [stage_name, path, err, img.get_width(), img.get_height()])
