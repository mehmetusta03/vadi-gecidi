extends "res://scripts/ui_base.gd"
## Kosu bitince sonuc ekrani.

var won := false
var rows := []      # [[baslik, deger], ...]
var broken := []    # kirilan rekorlar


func _ready() -> void:
	setup(0.66)
	var col := Color("7CFC7C") if won else Color("ff5a4d")
	label(self, "VADİDEN KAÇTIN!" if won else "VADİ SENİ YUTTU", 28, Vector2(0, 48), col, W, true)
	if not broken.is_empty():
		label(self, "YENİ REKOR: " + ", ".join(broken), 11, Vector2(0, 92), GOLD, W, true)
	panel(self, Vector2(200, 116), Vector2(240, 18 + rows.size() * 20))
	var y := 125.0
	for r in rows:
		label(self, r[0], 10, Vector2(216, y), Color(0.75, 0.85, 0.75))
		var v := label(self, r[1], 10, Vector2(330, y), Color.WHITE, 94)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		y += 20.0
	var b := button(self, "Bir daha", Vector2(168, y + 20), Vector2(145, 26), Game.goto.bind("res://main.tscn"))
	button(self, "Ana menü", Vector2(327, y + 20), Vector2(145, 26), Game.goto.bind("res://menu.tscn"))
	b.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		Game.goto("res://main.tscn")
	elif event.is_action_pressed("ui_cancel"):
		Game.goto("res://menu.tscn")
	get_viewport().set_input_as_handled()
