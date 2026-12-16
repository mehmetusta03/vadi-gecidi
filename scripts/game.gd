extends CanvasLayer
## Otomatik yuklenen "Game": kalici ayarlar, ayarlarin uygulanmasi, yukleme ekrani ve sahne gecisi.

signal changed(key: String)

const PATH := "user://ayarlar.cfg"
const DEFAULTS := {
	"difficulty": 1,    # 0 kolay, 1 normal, 2 zor
	"sensitivity": 1.0,
	"invert_y": false,
	"fov": 75.0,
	"fullscreen": false,
	"vsync": true,
	"quality": 1,       # 0 dusuk, 1 orta, 2 yuksek
	"show_fps": false,
	"vol_master": 0.8,
	"vol_sfx": 0.9,
	"vol_music": 0.5,
}
const LIMITS := {
	"difficulty": [0, 2], "quality": [0, 2], "sensitivity": [0.2, 3.0], "fov": [60.0, 100.0],
	"vol_master": [0.0, 1.0], "vol_sfx": [0.0, 1.0], "vol_music": [0.0, 1.0],
}
const HP_SCALE := [0.7, 1.0, 1.3]
const DMG_SCALE := [0.5, 0.8, 1.1]

var values := DEFAULTS.duplicate()
var loading := false
var cover: ColorRect
var fps_l: Label
var world_env: Environment
var world_sun: DirectionalLight3D


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	cover = ColorRect.new()
	cover.color = Color("0d1311")
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.visible = false
	add_child(cover)
	var l := Label.new()
	l.text = "Vadi hazırlanıyor..."
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", Color("ffd23f"))
	cover.add_child(l)
	fps_l = Label.new()
	fps_l.position = Vector2(588, 342)
	fps_l.add_theme_font_size_override("font_size", 8)
	fps_l.add_theme_constant_override("outline_size", 3)
	fps_l.add_theme_color_override("font_outline_color", Color.BLACK)
	add_child(fps_l)
	load_settings()
	load_records()
	apply_all()


func _process(_delta: float) -> void:
	if fps_l.visible:
		fps_l.text = "%d FPS" % Engine.get_frames_per_second()


# ---------- Ayarlar ----------
func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	for k in DEFAULTS:
		values[k] = sanitize(k, cf.get_value("ayarlar", k, DEFAULTS[k]))


## Bozuk ya da elle degistirilmis dosyaya karsi: yanlis tur varsayilana doner, sayilar sinirlanir
func sanitize(key: String, v):
	var def = DEFAULTS[key]
	if def is bool:
		return v if v is bool else def
	if not (v is int or v is float) or is_nan(v):
		return def
	v = clamp(v, LIMITS[key][0], LIMITS[key][1])
	return int(v) if def is int else float(v)


func put(key: String, v) -> void:
	values[key] = sanitize(key, v)
	apply(key)
	save()
	changed.emit(key)


func reset() -> void:
	values = DEFAULTS.duplicate()
	apply_all()
	save()


func save() -> void:
	var cf := ConfigFile.new()
	for k in values:
		cf.set_value("ayarlar", k, values[k])
	var err := cf.save(PATH)
	if err != OK:
		push_warning("Ayarlar kaydedilemedi: %s" % error_string(err))


func apply_all() -> void:
	for k in values:
		apply(k)


func apply(key: String) -> void:
	match key:
		"fullscreen":
			var want := Window.MODE_FULLSCREEN if values.fullscreen else Window.MODE_WINDOWED
			var win := get_window()
			if values.fullscreen != (win.mode == Window.MODE_FULLSCREEN):
				win.mode = want
		"vsync":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values.vsync else DisplayServer.VSYNC_DISABLED)
		"quality":
			apply_quality()
		"show_fps":
			fps_l.visible = values.show_fps
		"vol_master":
			set_volume("Master", values.vol_master)
		"vol_sfx":
			set_volume("Efekt", values.vol_sfx)
		"vol_music":
			set_volume("Muzik", values.vol_music)


func set_volume(bus: String, v: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(i, linear_to_db(max(v, 0.0001)))
	AudioServer.set_bus_mute(i, v <= 0.0)


## Sahneler kendi isik ve ortamlarini buraya bildirir, kalite ayari onlara uygulanir
func register_world(env: Environment, sun: DirectionalLight3D) -> void:
	world_env = env
	world_sun = sun
	apply_quality()


## Dusuk: pilde calisan dizustu icin. Orta: parlama ve SSAO yok. Yuksek: hepsi acik.
func apply_quality() -> void:
	var q: int = values.quality
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_2X if q == 2 else Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if q == 2 else Viewport.SCREEN_SPACE_AA_FXAA
	vp.scaling_3d_scale = [0.6, 0.9, 1.0][q]
	RenderingServer.directional_shadow_atlas_set_size(4096 if q == 2 else 2048, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(
		RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if q == 2 else RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
	if world_env:
		world_env.ssao_enabled = q == 2
		world_env.glow_enabled = q == 2
	if is_instance_valid(world_sun):
		world_sun.directional_shadow_max_distance = [40.0, 70.0, 90.0][q]
		world_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q == 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS


func hp_scale() -> float:
	return HP_SCALE[values.difficulty]


func dmg_scale() -> float:
	return DMG_SCALE[values.difficulty]


## Olunce kac kez kontrol noktasindan devam edilebilir
func spare_lives() -> int:
	return [4, 2, 1][values.difficulty]


# ---------- Rekorlar ----------
const REC_PATH := "user://rekorlar.cfg"
var records := [{}, {}, {}]


func clock(sec: float) -> String:
	return "%d:%02d" % [int(sec) / 60, int(sec) % 60]


func load_records() -> void:
	var cf := ConfigFile.new()
	cf.load(REC_PATH)
	for d in 3:
		for k in ["runs", "wins", "kills", "best"]:
			var v = cf.get_value(str(d), k, 0)
			records[d][k] = v if (v is int or v is float) and not is_nan(v) and v >= 0 else 0


func save_records() -> void:
	var cf := ConfigFile.new()
	for d in 3:
		for k in records[d]:
			cf.set_value(str(d), k, records[d][k])
	if cf.save(REC_PATH) != OK:
		push_warning("Rekorlar kaydedilemedi")


func run_started() -> void:
	records[values.difficulty].runs += 1
	save_records()


## Kirilan rekorlarin adlarini doner
func run_ended(d: int, won: bool, sec: float, kills: int) -> Array:
	var r: Dictionary = records[d]
	var broken := []
	if won:
		if r.wins == 0 or sec < r.best:
			r.best = sec
			broken.append("en iyi süre")
		r.wins += 1
	if kills > r.kills:
		r.kills = kills
		broken.append("en çok yaratık")
	save_records()
	return broken


# ---------- Sahne gecisi ----------
## Harita kurulurken oyun birkac saniye donar; once yukleme ekrani cizilir
func goto(scene: String) -> void:
	if loading:
		return
	loading = true
	cover.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for i in 3:
		await get_tree().process_frame
	get_tree().paused = false
	get_tree().change_scene_to_file(scene)
	for i in 3:
		await get_tree().process_frame
	cover.visible = false
	loading = false
