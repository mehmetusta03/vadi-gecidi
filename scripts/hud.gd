extends CanvasLayer
## Ekran arayuzu: hedef, kalan mesafe, ilerleme cubugu, hedef isareti, can/dayaniklilik,
## alet cubugu, cevre haritasi, mesajlar.

const MapB = preload("res://scripts/map.gd")
const VX = preload("res://scripts/vx.gd")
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
const SKILL_COL := [Color(0.25, 0.65, 0.95, 0.75), Color(0.95, 0.5, 0.1, 0.75)]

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
var ban_t := -1.0
var storm_l: Label
var storm_fill: ColorRect
var lives_l: Label
var hit_l: Label
var hit_a := 0.0
var ammo_l := []
var boss_bg: ColorRect
var boss_fill: ColorRect
var boss_l: Label
var mm_t := 0.0
var hint_l: Label
var dash_l: Label
var rage_r: ColorRect
var rage_m: ShaderMaterial
var rage_k := 0.0
var rage_on := 0.0
var rage_flash := 0.0
var combo_l: Label
var combo_s := 1.0
var rage_bar: ColorRect
var skill_fill := []
var skill_style := []
var skill_l := []
var prompt_l: Label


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
	rage_r = rect(Vector2.ZERO, Vector2(W, H), Color.WHITE)
	rage_m = ShaderMaterial.new()
	rage_m.shader = load("res://shaders/rage.gdshader")
	rage_m.set_shader_parameter("noise_tex", VX.noise_tex(0.03, 256, false, 5))
	rage_r.material = rage_m
	rage_r.visible = false
	combo_l = lbl("", 22, Vector2(W / 2 + 34, H / 2 - 30), Color("ffb02e"))
	rage_bar = rect(Vector2(W / 2 - 60, H / 2 + 24), Vector2(0, 3), Color("ff8a1e"))
	obj_l = lbl("HEDEF: Tahliye noktasına ulaş", 11, Vector2(0, 5), Color("ffd23f"), true, W)
	prog_bg = rect(Vector2(W / 2 - 110, 22), Vector2(220, 5), Color(0, 0, 0, 0.6))
	prog_fill = rect(Vector2(W / 2 - 110, 22), Vector2(0, 5), Color("39ff88"))
	storm_fill = rect(Vector2(W / 2 - 110, 22), Vector2(0, 5), Game.info().bar)
	for cp in main.checkpoints:
		var f: float = (MapB.Z_START - cp.z) / (MapB.Z_START - MapB.Z_END)
		rect(Vector2(W / 2 - 110 + f * 220 - 1, 20), Vector2(2, 9), Color("ff9a2e"))
	prog_me = rect(Vector2(W / 2 - 110, 19), Vector2(3, 11), Color.WHITE)
	dist_l = lbl("", 9, Vector2(0, 30), Color.WHITE, true, W)
	time_l = lbl("", 8, Vector2(W / 2 + 115, 19), Color(1, 1, 1, 0.8))
	storm_l = lbl("", 9, Vector2(0, 41), Color("ffb08a"), true, W)
	msg_l = lbl("", 10, Vector2(0, 56), Color("e0c3ff"), true, W)
	lbl("+", 14, Vector2(W / 2 - 4.5, H / 2 - 11), Color(0.6, 1, 0.6, 0.9))
	hit_l = lbl("×", 20, Vector2(W / 2 - 6, H / 2 - 16), Color.WHITE)
	boss_l = lbl(Game.info().boss, 10, Vector2(0, 72), Color("ff8a3c"), true, W)
	boss_bg = rect(Vector2(W / 2 - 101, 87), Vector2(202, 7), Color(0, 0, 0, 0.7))
	boss_fill = rect(Vector2(W / 2 - 100, 88), Vector2(200, 5), Color("ff6a2a"))
	set_boss(-1.0)
	ban_l = lbl("", 24, Vector2(0, 94), Color("7CFC7C"), true, W)
	ban_s = lbl("", 11, Vector2(0, 127), Color.WHITE, true, W)
	hint_l = lbl("WASD yürü · Shift koş · Boşluk zıpla · Sol tık ateş\nQ / sağ tık: atıl · F buz · G öfke · 1-6 / tekerlek: silah\nR: baştan başla · Esc: menü", 7, Vector2(6, 4), Color(1, 1, 1, 0.8))
	prompt_l = lbl("", 14, Vector2(0, H / 2 + 34), Color("ffd23f"), true, W)
	wp_l = lbl("", 8, Vector2.ZERO, Color("ffb347"))
	# can ve dayaniklilik
	lives_l = lbl("", 8, Vector2(62, H - 37), Color(0.85, 0.95, 0.85))
	hp_l = lbl("CAN 100", 9, Vector2(8, H - 38), Color("ffd23f"))
	rect(Vector2(8, H - 24), Vector2(100, 7), Color(0, 0, 0, 0.7))
	hp_fill = rect(Vector2(9, H - 23), Vector2(98, 5), Color("e74c3c"))
	rect(Vector2(8, H - 14), Vector2(100, 5), Color(0, 0, 0, 0.7))
	st_fill = rect(Vector2(9, H - 13), Vector2(98, 3), Color("7fd3f7"))
	dash_l = lbl("Q", 9, Vector2(112, H - 20), Color("7fd3f7"))
	# yetenekler: alttan yukari dolar, hazir olunca parlar
	for i in 2:
		var bx := Vector2(522 + i * 56, H - 40)
		var bg := Panel.new()
		bg.position = bx
		bg.size = Vector2(52, 34)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sst := StyleBoxFlat.new()
		sst.bg_color = Color(0, 0, 0, 0.55)
		sst.set_corner_radius_all(3)
		sst.set_border_width_all(1)
		bg.add_theme_stylebox_override("panel", sst)
		root.add_child(bg)
		skill_style.append(sst)
		skill_fill.append(rect(bx + Vector2(2, 32), Vector2(48, 0), SKILL_COL[i]))
		skill_l.append(lbl(["F", "G"][i] + "\n" + ["Buz", "ÖFKE"][i], 9, bx + Vector2(0, 2), Color.WHITE, true, 52))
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
		var am := Label.new()
		am.position = Vector2(sw - 34, 1)
		am.size.x = 30
		am.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		am.add_theme_font_size_override("font_size", 8)
		am.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pnl.add_child(am)
		ammo_l.append(am)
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
	update_rage(delta)
	hit_a = max(0.0, hit_a - delta * 6.0)
	hit_l.modulate.a = hit_a
	if ban_t > 0.0:
		ban_t -= delta
		ban_l.modulate.a = clamp(ban_t * 2.0, 0.0, 1.0)
		ban_s.modulate.a = ban_l.modulate.a
		if ban_t <= 0.0:
			banner("", "")
	update_waypoint()
	# cevre haritasi saniyede 20 kez cizilir, her karede degil
	mm_t -= delta
	if mm_t <= 0.0:
		mm_t = 0.05
		mm.queue_redraw()


func update_waypoint() -> void:
	# finalde pistin ustundeyken isaret gerekmez
	wp_l.visible = not (main.finale.active and main.finale.in_area())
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
	ban_t = -1.0
	ban_l.modulate.a = 1.0
	ban_s.modulate.a = 1.0
	ban_l.add_theme_color_override("font_color", col)


## Yazi bu kadar saniye sonra kendiliginden silinir
func banner_fade(sec: float) -> void:
	ban_t = sec


func hit(kill: bool) -> void:
	hit_a = 1.0 if not kill else 1.6
	hit_l.add_theme_color_override("font_color", Color("ff4d3d") if kill else Color.WHITE)


func set_lives(n: int) -> void:
	lives_l.text = "Yedek can: %d" % n


func set_ammo(p) -> void:
	for j in range(1, SLOTS):
		ammo_l[j].text = str(p.ammo[j]) if p.unlocked[j] else ""
		ammo_l[j].add_theme_color_override("font_color", Color("ff6a5a") if p.ammo[j] * 5 <= p.AMMO[j] else Color("ffd23f"))


func set_storm(active: bool, gap: float, p: float) -> void:
	storm_l.visible = active
	storm_fill.size.x = 220.0 * p
	storm_l.text = "%s %d m arkanda" % [Game.info().chaser, int(gap)] if gap > 0.0 else Game.info().caught
	storm_l.modulate = Color.WHITE if gap > 30.0 else Color(1.0, 0.45, 0.35)


## k: Kaya Kral'in kalan cani (0-1), -1 gizler
func set_boss(k: float) -> void:
	boss_l.visible = k >= 0.0
	boss_bg.visible = k >= 0.0
	boss_fill.visible = k >= 0.0
	boss_fill.size.x = 200.0 * max(k, 0.0)


## ice, rage: doluluk (0-1); active: kalan Ofke suresi (0-1)
func set_skills(ice: float, rage: float, active: float) -> void:
	var v := [ice, active if active > 0.0 else rage]
	for i in 2:
		var full: bool = v[i] >= 1.0 or (i == 1 and active > 0.0)
		var h: float = 30.0 * clamp(v[i], 0.0, 1.0)
		skill_fill[i].size.y = h
		skill_fill[i].position.y = H - 40 + 32 - h
		var pulse := 0.6 + 0.4 * sin(main.time * 7.0)
		skill_style[i].border_color = Color(1.0, 0.85, 0.25, pulse) if full else Color(1, 1, 1, 0.2)
		skill_l[i].modulate.a = 1.0 if full else 0.6
	rage_on = active


func rage_combo(n: int) -> void:
	combo_l.text = "x%d" % n if n > 0 else ""
	combo_s = 1.7


func update_rage(delta: float) -> void:
	# son saniyede alev soner ki bittigi belli olsun
	var want: float = clamp(rage_on * 6.0, 0.0, 1.0)
	rage_k = move_toward(rage_k, want, delta * 5.0)
	rage_flash = move_toward(rage_flash, 0.0, delta * 3.0)
	rage_r.visible = rage_k > 0.01 or rage_flash > 0.01
	rage_m.set_shader_parameter("k", rage_k)
	rage_m.set_shader_parameter("flash", rage_flash)
	rage_bar.size.x = 120.0 * rage_on
	combo_s = move_toward(combo_s, 1.0, delta * 4.0)
	combo_l.scale = Vector2.ONE * combo_s


## Atilma hazirsa Q parlar
func set_dash(ready: bool) -> void:
	dash_l.modulate.a = 1.0 if ready else 0.25


func set_prompt(text: String) -> void:
	prompt_l.text = text


func set_objective(text: String) -> void:
	obj_l.text = text


func flash() -> void:
	flash_a = 0.35


func set_health(v: float, top := 100.0) -> void:
	hp_l.text = "CAN %d" % int(ceil(v))
	hp_fill.size.x = 98.0 * v / top


func set_stamina(v: float, exhausted: bool) -> void:
	st_fill.size.x = 98.0 * v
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
			mm.draw_circle(cc, 2.0 if c.elite == "" else 3.0, {"kalkan": Color("ffc93d"), "coban": Color("4dff6a")}.get(c.elite, Color("ff4d4d")))
	var pf: Vector3 = -main.player.global_transform.basis.z
	mm.draw_line(Vector2(40, 40), Vector2(40, 40) + Vector2(pf.x, pf.z) * 8.0, Color("39ff88"), 1.5)
	mm.draw_circle(Vector2(40, 40), 2.5, Color.WHITE)
	mm.draw_rect(Rect2(0, 0, 80, 80), Color(1, 1, 1, 0.25), false, 1.0)
