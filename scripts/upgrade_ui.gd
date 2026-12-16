extends "res://scripts/ui_base.gd"
## Kontrol noktasinda uc guclendirmeden birini sectirir.

signal chosen(id: String)

var options := []
var age := 0.0
var done := false


func _ready() -> void:
	setup(0.6)
	label(self, "GÜÇLENDİRME SEÇ", 20, Vector2(0, 66), GOLD, W, true)
	label(self, "Fırtına seni bekliyor. Seçimin bu koşu boyunca geçerli.", 9, Vector2(0, 96), Color(0.85, 0.9, 0.85), W, true)
	for i in options.size():
		var o: Dictionary = options[i]
		var pos := Vector2(80 + i * 165, 124)
		var b := button(self, "", pos, Vector2(150, 120), pick.bind(i))
		label(b, str(i + 1), 9, Vector2(8, 6), Color(0.62, 0.75, 0.62))
		label(b, o.name, 12, Vector2(0, 34), GOLD, 150, true)
		var d := label(b, o.desc, 10, Vector2(10, 62), Color.WHITE, 0.0, true)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.size = Vector2(130, 40)
		for c in b.get_children():
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	age += delta


func pick(i: int) -> void:
	# savasirken ekrana basilan tus yanlislikla secim yapmasin
	if done or age < 0.35 or i >= options.size():
		return
	done = true
	Sfx.play("secim")
	chosen.emit(options[i].id)


func _unhandled_input(event: InputEvent) -> void:
	for i in options.size():
		if event.is_action_pressed("tool_%d" % (i + 1)):
			pick(i)
	get_viewport().set_input_as_handled()
