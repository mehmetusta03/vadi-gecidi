extends "res://scripts/ui_base.gd"
## Ana menu ve duraklatma menusunun ortak arayuzu: dugmeler, ayarlar ve kontroller sayfalari.

signal resume

const KEYS := [
	["WASD", "Yürü"], ["Shift", "Koş (dayanıklılık harcar)"], ["Q / sağ tık", "Atıl (o anda hasar almazsın)"], ["Boşluk", "Zıpla"],
	["F", "Buz Patlaması (8 yaratıkta dolar)"], ["G", "Öfke (25 yaratıkta dolar)"],
	["Fare", "Etrafa bak"], ["Sol tık (basılı tut)", "Ateş et"], ["1-6 / tekerlek", "Silah seç"], ["E", "Helikoptere bin"],
	["R", "Baştan başla"], ["Esc", "Duraklat / geri dön"],
]

var in_game := false
var pages := {}
var page := "root"
var refreshers := []
var armed: Button
var armed_text := ""


func _ready() -> void:
	setup(0.72 if in_game else 0.0)
	for p in ["root", "settings", "controls", "records", "levels"]:
		var c := Control.new()
		c.size = size
		add_child(c)
		pages[p] = c
	build_root(pages.root)
	build_settings(pages.settings)
	build_controls(pages.controls)
	build_records(pages.records)
	build_levels(pages.levels)
	show_page("root")


# ---------- Ana sayfa ----------
func build_root(c: Control) -> void:
	var items := []
	var x := 44.0
	var y := 150.0
	if in_game:
		x = W / 2 - 85
		y = 112.0
		label(c, "DURAKLATILDI", 24, Vector2(0, 64), GOLD, W, true)
		items = [
			["Devam et", func(): resume.emit(), false],
			["Ayarlar", show_page.bind("settings"), false],
			["Kontroller", show_page.bind("controls"), false],
			["Baştan başla", Game.goto.bind("res://main.tscn"), true],
			["Ana menüye dön", Game.goto.bind("res://menu.tscn"), true],
			["Oyundan çık", func(): get_tree().quit(), true],
		]
	else:
		label(c, "VADİ GEÇİDİ", 38, Vector2(42, 46), GOLD)
		label(c, "Fırtına arkanda. Zirve önünde. Durma.", 11, Vector2(44, 100), Color(0.9, 0.93, 0.88))
		items = [
			["Oyuna başla", show_page.bind("levels"), false],
			["Ayarlar", show_page.bind("settings"), false],
			["Rekorlar", show_page.bind("records"), false],
			["Kontroller", show_page.bind("controls"), false],
			["Çıkış", func(): get_tree().quit(), false],
		]
	for it in items:
		var b := button(c, it[0], Vector2(x, y), Vector2(170, 25), Callable())
		b.pressed.connect(_on_root.bind(b, it[1], it[2]))
		y += 31.0


## Ilerlemeyi silen dugmeler iki kez basilinca calisir
func _on_root(b: Button, cb: Callable, confirm: bool) -> void:
	if confirm and armed != b:
		disarm()
		armed = b
		armed_text = b.text
		b.text = "İlerleme silinir, emin misin?"
		return
	disarm()
	cb.call()


func disarm() -> void:
	if armed:
		armed.text = armed_text
	armed = null


# ---------- Ayarlar ----------
const CTL := 138.0   # satir icinde kontrolun baslangici
const CTL_W := 124.0


func build_settings(c: Control) -> void:
	panel(c, Vector2(26, 34), Vector2(588, 290))
	label(c, "AYARLAR", 18, Vector2(26, 42), GOLD, 588, true)
	var x := 42.0
	var y := 80.0
	section(c, "OYUN", x, y)
	choice(c, "Zorluk", "difficulty", ["Kolay", "Normal", "Zor"], x, y + 18)
	slider(c, "Fare hassasiyeti", "sensitivity", 0.05, "%.2f", x, y + 43)
	toggle(c, "Ters dikey bakış", "invert_y", x, y + 68)
	slider(c, "Görüş alanı (FOV)", "fov", 1.0, "%d°", x, y + 93)
	section(c, "SES", x, y + 124)
	slider(c, "Genel", "vol_master", 0.05, "%.2f", x, y + 142)
	slider(c, "Efektler", "vol_sfx", 0.05, "%.2f", x, y + 167)
	slider(c, "Müzik", "vol_music", 0.05, "%.2f", x, y + 192)
	x = 334.0
	section(c, "GÖRÜNTÜ", x, y)
	choice(c, "Grafik kalitesi", "quality", ["Düşük", "Orta", "Yüksek"], x, y + 18)
	toggle(c, "Tam ekran", "fullscreen", x, y + 43)
	toggle(c, "Dikey eşitleme", "vsync", x, y + 68)
	toggle(c, "FPS göster", "show_fps", x, y + 93)
	button(c, "Geri", Vector2(334, 288), Vector2(124, 24), show_page.bind("root"))
	button(c, "Varsayılana dön", Vector2(472, 288), Vector2(124, 24), func():
		Game.reset()
		refresh())


func section(c: Control, text: String, x: float, y: float) -> void:
	label(c, text, 9, Vector2(x, y), Color(0.62, 0.75, 0.62))


func choice(c: Control, text: String, key: String, names: Array, x: float, y: float) -> void:
	label(c, text, 10, Vector2(x, y + 3))
	var b := button(c, "", Vector2(x + CTL, y), Vector2(CTL_W, 20), func():
		Game.put(key, (Game.values[key] + 1) % names.size())
		refresh())
	refreshers.append(func(): b.text = names[Game.values[key]])


func toggle(c: Control, text: String, key: String, x: float, y: float) -> void:
	label(c, text, 10, Vector2(x, y + 3))
	var b := button(c, "", Vector2(x + CTL, y), Vector2(CTL_W, 20), func():
		Game.put(key, not Game.values[key])
		refresh())
	refreshers.append(func(): b.text = "Açık" if Game.values[key] else "Kapalı")


func slider(c: Control, text: String, key: String, step: float, fmt: String, x: float, y: float) -> void:
	label(c, text, 10, Vector2(x, y + 3))
	var s := HSlider.new()
	s.min_value = Game.LIMITS[key][0]
	s.max_value = Game.LIMITS[key][1]
	s.step = step
	s.position = Vector2(x + CTL, y + 2)
	s.size = Vector2(92, 16)
	c.add_child(s)
	var v := label(c, "", 10, Vector2(x + CTL + 97, y + 3), GOLD)
	s.value_changed.connect(func(val: float):
		Game.put(key, val)
		v.text = fmt % val)
	refreshers.append(func():
		s.set_value_no_signal(Game.values[key])
		v.text = fmt % Game.values[key])


# ---------- Bolum secme ----------
func build_levels(c: Control) -> void:
	label(c, "BÖLÜM SEÇ", 20, Vector2(0, 52), GOLD, W, true)
	var cards := [
		["VADİ GEÇİDİ", "Fırtınadan kaç,\nhelikoptere bin.\nBitirince devam edersin.", ""],
		["KARLI DAĞ", "Çığdan kaç, zirveye tırman.\n2 silah ve 3 güçlendirme\nseninle başlar.", "Kilitli\nÖnce Vadi Geçidi'ni bitir."],
		["ŞEHİR", "Zehirli sisten kaç, çatıya çık.\n3 silah ve 4 güçlendirme\nseninle başlar.", "Kilitli\nÖnce Karlı Dağ'ı bitir."],
	]
	for i in 3:
		var open := Game.unlocked(i + 1)
		var b := button(c, "", Vector2(44 + i * 188, 92), Vector2(176, 130), Game.start_level.bind(i + 1) if open else Callable())
		b.name = "bolum%d" % (i + 1)
		b.disabled = not open
		label(b, "%d. BÖLÜM" % (i + 1), 9, Vector2(0, 16), Color(0.62, 0.75, 0.62), 176, true)
		label(b, cards[i][0], 16, Vector2(0, 34), GOLD if open else Color(0.55, 0.55, 0.55), 176, true)
		label(b, cards[i][1] if open else cards[i][2], 9, Vector2(0, 70), Color.WHITE if open else Color(0.7, 0.7, 0.7), 176, true)
		for n in b.get_children():
			n.size.x = 176
			n.position.x = 0
			n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button(c, "Geri", Vector2(245, 250), Vector2(150, 24), show_page.bind("root"))


# ---------- Rekorlar ----------
func build_records(c: Control) -> void:
	panel(c, Vector2(70, 30), Vector2(500, 300))
	label(c, "REKORLAR", 18, Vector2(70, 36), GOLD, 500, true)
	var cols := [92.0, 220.0, 335.0, 470.0]
	for lv in 3:
		var y := 64.0 + lv * 76.0
		label(c, ["1. VADİ GEÇİDİ", "2. KARLI DAĞ", "3. ŞEHİR"][lv], 9, Vector2(cols[0], y), GOLD)
		for i in 3:
			label(c, ["En iyi süre", "En çok yaratık", "Kaçış"][i], 9, Vector2(cols[i + 1], y), Color(0.62, 0.75, 0.62))
		for d in 3:
			var cells := []
			for i in 4:
				cells.append(label(c, "", 10, Vector2(cols[i], y + 15 + d * 17)))
			var x := Game.suffix(lv + 1)
			refreshers.append(func():
				var r: Dictionary = Game.records[d]
				cells[0].text = ["Kolay", "Normal", "Zor"][d]
				cells[1].text = Game.clock(r["best" + x]) if r["wins" + x] > 0 else "-"
				cells[2].text = str(r["kills" + x]) if r["runs" + x] > 0 else "-"
				cells[3].text = "%d / %d" % [r["wins" + x], r["runs" + x]])
	button(c, "Geri", Vector2(245, 297), Vector2(150, 24), show_page.bind("root"))


func refresh() -> void:
	for r in refreshers:
		r.call()


# ---------- Kontroller ----------
func build_controls(c: Control) -> void:
	panel(c, Vector2(130, 26), Vector2(380, 308))
	label(c, "KONTROLLER", 18, Vector2(130, 32), GOLD, 380, true)
	var y := 64.0
	for k in KEYS:
		label(c, k[0], 10, Vector2(160, y), GOLD)
		label(c, k[1], 10, Vector2(310, y))
		y += 18.5
	button(c, "Geri", Vector2(245, 300), Vector2(150, 23), show_page.bind("root"))


# ---------- Sayfa gecisi ----------
func show_page(p: String) -> void:
	disarm()
	page = p
	for k in pages:
		pages[k].visible = k == p
	refresh()
	for n in pages[p].get_children():
		if n is Button:
			n.grab_focus()
			break


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or Game.loading or not event.is_action_pressed("ui_cancel"):
		return
	if page != "root":
		show_page("root")
	elif in_game:
		resume.emit()
	get_viewport().set_input_as_handled()
