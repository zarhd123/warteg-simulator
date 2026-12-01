# Dev-only: dump layout tree untuk debug.
# Jalankan: ./tools/godot --headless --path godot/ -s res://scripts/debug_layout.gd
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
		print("ROOT size=", root.size, " main rect=", _main.get_rect())
		_dump(_main, 0)
		return true
	return false

func _dump(n: Node, depth: int) -> void:
	if depth > 5:
		return
	var pad := ""
	for i in range(depth):
		pad += "  "
	if n is Control:
		var c := n as Control
		var extra := ""
		if c is Label:
			extra = " text='%s'" % (c as Label).text
		elif c is Button:
			extra = " text='%s'" % (c as Button).text
		print(pad, n.name, " ", c.get_rect(), " vis=", c.visible, extra)
	for ch in n.get_children():
		_dump(ch, depth + 1)
