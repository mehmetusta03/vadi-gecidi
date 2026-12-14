extends CanvasLayer
## Ekran arayuzu: hedef, kalan mesafe, ilerleme cubugu, hedef isareti, can/dayaniklilik,
## alet cubugu, cevre haritasi, mesajlar.

const MapB = preload("res://scripts/map.gd")
const W := 640.0
const H := 360.0
const NAMES := ["Şok tabancası", "Pompalı", "Otomatik tüfek", "Bomba atar", "Plazma topu", "Roketatar"]
const DESC := [
	"Şok tabancası: başlangıç silahı. Basılı tutunca seri ateş eder.",
	"Pompalı: yakın mesafede çok güçlü, 8 saçma atar.",
	"Otomatik tüfek: çok hızlı seri ateş, uzak mesafede isabetli.",
	"Bomba atar: kavisli atış, alan hasarı.",
	"Plazma topu: hızlı ve güçlü enerji topu, alan hasarı.",
	"Roketatar: en güçlü silah, geniş alan hasarı.",
]
const SLOTS := 6
var main
var root: Control
var obj_l: Label
var dist_l: Label
var time_l: Label
var prog_bg: ColorRect
var prog_fill: ColorRect
var prog_me: ColorRect
var msg_l: Label
var msg_t := 0.0
var ban_l: Label
var ban_s: Label
var hp_fill: ColorRect
var hp_l: Label
var st_fill: ColorRect
var slot_labels := []
var slots := []
var slot_styles := []
var desc_l: Label
var mm: Control
var wp_l: Label
var flash_r: ColorRect
var flash_a := 0.0
var hint_l: Label


func lbl(text: String, size: int, pos: Vector2, col := Color.WHITE, center := false, w := 0.0) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 4)
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if w > 0:
		l.size.x = w
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(l)
	return l


func rect(pos: Vector2, size: Vector2, col: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = size
	r.color = col
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(r)
	return r


func _ready() -> void:
	root = Control.new()
	root.size = Vector2(W, H)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	flash_r = rect(Vector2.ZERO, Vector2(W, H), Color(0.8, 0, 0, 0))
	obj_l = lbl("HEDEF: Tahliye noktasına ulaş", 11, Vector2(0, 5), Color("ffd23f"), true, W)
	prog_bg = rect(Vector2(W / 2 - 110, 22), Vector2(220, 5), Color(0, 0, 0, 0.6))
	prog_fill = rect(Vector2(W / 2 - 110, 22), Vector2(0, 5), Color("39ff88"))
	for cp in main.checkpoints:
		var f: float = (MapB.Z_START - cp.z) / (MapB.Z_START - MapB.Z_END)
		rect(Vector2(W / 2 - 110 + f * 220 - 1, 20), Vector2(2, 9), Color("ff9a2e"))
	prog_me = rect(Vector2(W / 2 - 110, 19), Vector2(3, 11), Color.WHITE)
	dist_l = lbl("", 9, Vector2(0, 30), Color.WHITE, true, W)
	time_l = lbl("", 8, Vector2(W / 2 + 115, 19), Color(1, 1, 1, 0.8))
	msg_l = lbl("", 10, Vector2(0, 50), Color("e0c3ff"), true, W)
	lbl("+", 14, Vector2(W / 2 - 4.5, H / 2 - 11), Color(0.6, 1, 0.6, 0.9))
	ban_l = lbl("", 26, Vector2(0, 118), Color("7CFC7C"), true, W)
	ban_s = lbl("", 11, Vector2(0, 156), Color.WHITE, true, W)
	hint_l = lbl("WASD yürü · Shift koş · Boşluk zıpla · Fare bak · Sol tık ateş\n1-6 / tekerlek: silah · R: baştan başla · Esc: fare", 7, Vector2(6, 4), Color(1, 1, 1, 0.8))
	wp_l = lbl("", 8, Vector2.ZERO, Color("ffb347"))
	# can ve dayaniklilik
	hp_l = lbl("CAN 100", 9, Vector2(8, H - 38), Color("ffd23f"))
	rect(Vector2(8, H - 24), Vector2(100, 7), Color(0, 0, 0, 0.7))
	hp_fill = rect(Vector2(9, H - 23), Vector2(98, 5), Color("e74c3c"))
	rect(Vector2(8, H - 14), Vector2(100, 5), Color(0, 0, 0, 0.7))
	st_fill = rect(Vector2(9, H - 13), Vector2(98, 3), Color("7fd3f7"))
	# alet cubugu
	var sw := 62.0
	var gap := 3.0
	var x0 := W / 2 - (sw * SLOTS + gap * (SLOTS - 1)) / 2
	for i in SLOTS:
		var pnl := Panel.new()
		pnl.position = Vector2(x0 + i * (sw + gap), H - 34)
		pnl.size = Vector2(sw, 28)
		pnl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0, 0, 0, 0.5)
		st.set_border_width_all(1)
		st.set_corner_radius_all(3)
		st.border_color = Color(1, 1, 1, 0.2)
		pnl.add_theme_stylebox_override("panel", st)
		root.add_child(pnl)
		slots.append(pnl)
		slot_styles.append(st)
		var l := Label.new()
		l.text = "%d\n%s" % [i + 1, NAMES[i]]
		l.position = Vector2(4, 1)
		l.add_theme_font_size_override("font_size", 7)
		l.add_theme_constant_override("line_spacing", -2)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pnl.add_child(l)
		slot_labels.append(l)
	desc_l = lbl("", 7, Vector2(120, H - 47), Color(0.85, 0.92, 1.0), true, W - 240)
	mm = Control.new()
	mm.position = Vector2(W - 86, 6)
	mm.size = Vector2(80, 80)
	mm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mm.draw.connect(_draw_mm)
	root.add_child(mm)
	set_tool(0)


func _process(delta: float) -> void:
	msg_t -= delta
	msg_l.visible = msg_t > 0
	msg_l.modulate.a = clamp(msg_t * 2.0, 0.0, 1.0)
	flash_a = max(0.0, flash_a - delta * 1.5)
	flash_r.color = Color(0.8, 0, 0, flash_a)
	if main.time > 25.0:
		hint_l.modulate.a = max(0.0, hint_l.modulate.a - delta * 0.5)
	update_waypoint()
	mm.queue_redraw()


func update_waypoint() -> void:
	var cam: Camera3D = main.player.cam
	var tgt: Dictionary = main.next_target()
	var wp: Vector3 = tgt.pos + Vector3.UP * 2.5
	var dist := int(main.player.global_position.distance_to(tgt.pos))
	wp_l.text = "◆ %s  %d m" % [tgt.name, dist]
	var vp := get_viewport().get_visible_rect().size
	var sp := Vector2(W / 2, H - 50)
	if not cam.is_position_behind(wp):
		sp = cam.unproject_position(wp) / vp * Vector2(W, H)
	sp.x = clamp(sp.x - 30, 4, W - 90)
	sp.y = clamp(sp.y, 40, H - 60)
	wp_l.position = sp


func set_progress(p: float, rem: int, t: float) -> void:
	prog_fill.size.x = 220.0 * p
	prog_me.position.x = W / 2 - 110 + 220.0 * p - 1
	dist_l.text = "Kalan mesafe: %d m" % rem
	time_l.text = "%d:%02d" % [int(t) / 60, int(t) % 60]


func msg(text: String, dur := 2.5) -> void:
	msg_l.text = text
	msg_t = dur


func banner(a: String, b: String, col := Color("7CFC7C")) -> void:
	ban_l.text = a
	ban_s.text = b
	ban_l.add_theme_color_override("font_color", col)


func flash() -> void:
	flash_a = 0.35


func set_health(v: float) -> void:
	hp_l.text = "CAN %d" % int(ceil(v))
	hp_fill.size.x = 98.0 * v / 100.0


func set_stamina(v: float, exhausted: bool) -> void:
	st_fill.size.x = 98.0 * v / 100.0
	st_fill.color = Color("ff9a2e") if exhausted else Color("7fd3f7")


func set_unlocked(u: Array) -> void:
	for j in SLOTS:
		slot_labels[j].text = "%d\n%s" % [j + 1, NAMES[j]] if u[j] else "%d\n???" % (j + 1)
		slot_labels[j].modulate.a = 1.0 if u[j] else 0.45


func set_tool(i: int) -> void:
	for j in SLOTS:
		slot_styles[j].border_color = Color("ffd23f") if j == i else Color(1, 1, 1, 0.2)
		slot_styles[j].set_border_width_all(2 if j == i else 1)
	desc_l.text = DESC[i]


func _draw_mm() -> void:
	if main == null or main.player == null:
		return
	var R := 45.0
	var s := 40.0 / R
	var pp: Vector3 = main.player.global_position
	var tr := func(x: float, z: float) -> Vector2:
		return Vector2(40.0 + (x - pp.x) * s, 40.0 + (z - pp.z) * s)
	mm.draw_rect(Rect2(0, 0, 80, 80), Color(0.05, 0.07, 0.06, 0.7))
	var pts := PackedVector2Array()
	var z := pp.z + R
	while z > pp.z - R:
		pts.append(tr.call(MapB.px(z), z))
		z -= 3.0
	mm.draw_polyline(pts, Color(0.75, 0.6, 0.4, 0.9), 3.0)
	var pts2 := PackedVector2Array()
	var z2: float = min(pp.z + R, MapB.BR_A)
	while z2 > max(pp.z - R, MapB.BR_B):
		pts2.append(tr.call(MapB.pxb(z2), z2))
		z2 -= 3.0
	if pts2.size() > 1:
		mm.draw_polyline(pts2, Color(0.75, 0.6, 0.4, 0.9), 3.0)
	for pk in main.pickups:
		if is_instance_valid(pk.node):
			var pc: Vector2 = tr.call(pk.node.global_position.x, pk.node.global_position.z)
			if Rect2(0, 0, 80, 80).has_point(pc):
				mm.draw_circle(pc, 3.0, Color("4de6ff"))
	for cp in main.checkpoints:
		var c2: Vector2 = tr.call(cp.pos.x, cp.pos.z)
		if Rect2(0, 0, 80, 80).has_point(c2):
			mm.draw_rect(Rect2(c2 - Vector2(2.5, 2.5), Vector2(5, 5)), Color("ff9a2e") if not cp.reached else Color(0.5, 0.5, 0.5))
	var f: Vector3 = main.info.finish
	var fc: Vector2 = tr.call(f.x, f.z)
	if Rect2(0, 0, 80, 80).has_point(fc):
		mm.draw_circle(fc, 4.0, Color("39ff88"))
	for c in main.get_tree().get_nodes_in_group("creatures"):
		var cc: Vector2 = tr.call(c.global_position.x, c.global_position.z)
		if Rect2(0, 0, 80, 80).has_point(cc):
			mm.draw_circle(cc, 2.0, Color("ff4d4d"))
	var pf: Vector3 = -main.player.global_transform.basis.z
	mm.draw_line(Vector2(40, 40), Vector2(40, 40) + Vector2(pf.x, pf.z) * 8.0, Color("39ff88"), 1.5)
	mm.draw_circle(Vector2(40, 40), 2.5, Color.WHITE)
	mm.draw_rect(Rect2(0, 0, 80, 80), Color(1, 1, 1, 0.25), false, 1.0)
