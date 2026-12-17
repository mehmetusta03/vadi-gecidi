extends Node3D
## Ana sahne: ortam, harita, oyuncu, HUD, yolculuk hedefi (kontrol noktalari, tahliye),
## rastgele yaratik dogurma, mermiler ve efektler.

const VX = preload("res://scripts/vx.gd")
const MapB = preload("res://scripts/map.gd")
const PlayerS = preload("res://scripts/player.gd")
const CreatureS = preload("res://scripts/creature.gd")
const HudS = preload("res://scripts/hud.gd")
const ShocksS = preload("res://scripts/shocks.gd")
const FxS = preload("res://scripts/fx.gd")
const StormS = preload("res://scripts/storm.gd")
const DropS = preload("res://scripts/drops.gd")
const FinaleS = preload("res://scripts/finale.gd")
const UpgradeUI = preload("res://scripts/upgrade_ui.gd")
const EndUI = preload("res://scripts/end_ui.gd")
const MenuUI = preload("res://scripts/menu_ui.gd")

const WEIGHTS := {"zip": 3, "bot": 2, "viz": 2, "kaya": 1, "kiv": 2, "orm": 3, "bocek": 2}
const WEIGHTS_SNOW := {"penguen": 5, "kartop": 3, "buzcu": 3, "viz": 1, "orm": 1, "kaya": 1, "bocek": 2}
const WEIGHTS_CITY := {"kopek": 5, "drone": 3, "patlak": 3, "bot": 2, "orm": 1, "bocek": 2}
const PACK := {1: ["zip", "orm", "bot", "kiv"], 2: ["penguen", "kartop", "buzcu", "penguen"], 3: ["kopek", "kopek", "drone", "patlak", "bot"]}
const PACK_SHIELD := {1: ["bot", "zip", "kaya"], 2: ["buzcu", "penguen", "kartop"], 3: ["bot", "kopek"]}

## Kontrol noktalarinda cikan guclendirmeler (yalnizca sayisal, yeni mekanik yok)
const UPGRADES := [
	{"id": "dmg", "name": "Ağır mermi", "desc": "+%25 hasar"},
	{"id": "rate", "name": "Hızlı tetik", "desc": "+%20 atış hızı"},
	{"id": "hp", "name": "Kalın deri", "desc": "+30 can, canın dolar"},
	{"id": "speed", "name": "Hafif botlar", "desc": "+%12 hareket hızı"},
	{"id": "stam", "name": "Derin nefes", "desc": "+%50 dayanıklılık"},
	{"id": "regen", "name": "Çabuk toparlan", "desc": "Can iki kat hızlı yenilenir"},
	{"id": "ammo", "name": "Geniş cepler", "desc": "+%50 mermi kapasitesi, mermi dolar"},
	{"id": "aoe", "name": "Büyük patlama", "desc": "+%30 patlama alanı"},
	{"id": "leech", "name": "Can hırsızı", "desc": "Her yaratık 4 can verir"},
	{"id": "charge", "name": "Çabuk şarj", "desc": "Yetenekler %40 daha hızlı dolar"},
	{"id": "life", "name": "Yedek can", "desc": "Bir kez daha devam hakkı"},
]

var player
var hud
var storm
var drops
var finale
var lives := 2
var taken := []
var choices := 0
var choice_t := 0.0
var info: Dictionary
var checkpoints := []
var respawn_pos := Vector3.ZERO
var started := false
var finished := false
var respawning := false
var ai_paused := false
var run_time := 0.0
var deaths := 0
var run_difficulty := 1
var run_over := false
var snowfall: GPUParticles3D
var shocks
var time := 0.0
var spawn_t := 2.0
var front_z := 0.0     # yaratik dogurulan en ileri nokta: sayi sureye degil yola bagli
var pack_z := 0.0
var met_bocek := false
var met_elite := {}
var pack_n := 0
var pending_splits := 0
var kills := 0
var bolts := []
var fx
var beacon: Node3D
var hp_mult := 1.0
var pickups := []
var pause_layer: CanvasLayer

var autotest := false
var at_t := 0.0
var at_n := 0
var shot_dir := ""


func _ready() -> void:
	randomize()
	var ua := OS.get_cmdline_user_args()
	autotest = "--autotest" in ua
	if ua.size() >= 2 and ua[0] == "--shot":
		shot_dir = ua[1]
	for n in [2, 3]:
		if "--bolum%d" % n in ua:
			Game.level = n
	MapB.set_level(Game.level)
	setup_input()
	setup_env()
	fx = FxS.new()
	add_child(fx)

	var warm = CreatureS.new()
	warm.prewarm()
	warm.free()
	info = MapB.build(self)
	beacon = info.beacon
	for cp in info.checkpoints:
		checkpoints.append(build_checkpoint(cp))
	respawn_pos = info.start
	randomize_weapons(info.pickups)
	for pk in info.pickups:
		pickups.append(build_pickup(pk))

	player = PlayerS.new()
	player.main = self
	player.position = info.start
	add_child(player)
	if autotest or shot_dir != "":
		player.unlock_all()
	hud = HudS.new()
	hud.main = self
	add_child(hud)
	hud.set_unlocked(player.unlocked)
	hud.set_ammo(player)
	lives = Game.spare_lives()
	hud.set_lives(lives)
	storm = StormS.new()
	storm.main = self
	add_child(storm)
	drops = DropS.new()
	drops.main = self
	add_child(drops)
	finale = FinaleS.new()
	finale.main = self
	add_child(finale)
	Sfx.quiet()
	Sfx.loop("muzik", -10.0)
	Sfx.loop("ruzgar", -20.0)
	hud.msg(Game.info().intro, 8.0)
	pause_layer = CanvasLayer.new()
	pause_layer.layer = 10
	add_child(pause_layer)
	restore_run()
	if Game.level >= 2:
		build_wreck()
		build_snowfall()
	if Game.level == 3:
		shocks = ShocksS.new()
		shocks.main = self
		add_child(shocks)
		build_torch()
		Sfx.loop("yagmur", -14.0)
	if autotest:
		begin()
	if shot_dir != "":
		ai_paused = true
		player.set_process_unhandled_input(false)


func add_key(action: String, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var e := InputEventKey.new()
	e.physical_keycode = key
	InputMap.action_add_event(action, e)


func setup_input() -> void:
	add_key("move_forward", KEY_W)
	add_key("move_back", KEY_S)
	add_key("move_left", KEY_A)
	add_key("move_right", KEY_D)
	add_key("jump", KEY_SPACE)
	add_key("sprint", KEY_SHIFT)
	add_key("restart", KEY_R)
	add_key("interact", KEY_E)
	add_key("dash", KEY_Q)
	add_key("skill", KEY_F)
	add_key("super", KEY_G)
	if InputMap.action_get_events("dash").all(func(ev): return not ev is InputEventMouseButton):
		var rmb := InputEventMouseButton.new()
		rmb.button_index = MOUSE_BUTTON_RIGHT
		InputMap.action_add_event("dash", rmb)
	var keys := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6]
	for i in 6:
		add_key("tool_%d" % (i + 1), keys[i])


func setup_env() -> void:
	var sky_m := ProceduralSkyMaterial.new()
	sky_m.sky_top_color = Color(0.28, 0.45, 0.72)
	sky_m.sky_horizon_color = Color(0.75, 0.72, 0.68)
	sky_m.ground_horizon_color = Color(0.55, 0.55, 0.52)
	sky_m.ground_bottom_color = Color(0.2, 0.22, 0.2)
	sky_m.sun_angle_max = 25.0
	sky_m.sky_curve = 0.12
	var snowy := Game.level == 2
	if snowy:
		sky_m.sky_top_color = Color(0.13, 0.2, 0.4)
		sky_m.sky_horizon_color = Color(0.78, 0.66, 0.74)
		sky_m.ground_horizon_color = Color(0.62, 0.66, 0.78)
		sky_m.ground_bottom_color = Color(0.4, 0.46, 0.58)
	var city := Game.level == 3
	if city:
		sky_m.sky_top_color = Color(0.015, 0.02, 0.05)
		sky_m.sky_horizon_color = Color(0.17, 0.10, 0.24)
		sky_m.ground_horizon_color = Color(0.10, 0.07, 0.15)
		sky_m.ground_bottom_color = Color(0.02, 0.02, 0.04)
	var sky := Sky.new()
	sky.sky_material = sky_m
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.9
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.05
	e.ssao_enabled = true
	e.ssao_radius = 1.5
	e.ssao_intensity = 1.6
	e.glow_enabled = true
	e.glow_intensity = 0.45
	e.glow_bloom = 0.05
	e.fog_enabled = true
	e.fog_light_color = Color(0.68, 0.7, 0.72)
	e.fog_density = 0.0045
	e.fog_aerial_perspective = 0.5
	e.fog_sky_affect = 0.15
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	e.adjustment_contrast = 1.05
	if snowy:
		e.ambient_light_energy = 0.75
		e.tonemap_exposure = 0.92
		e.fog_light_color = Color(0.66, 0.7, 0.84)
		e.fog_density = 0.0065
	if city:
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color(0.36, 0.42, 0.66)
		e.ambient_light_energy = 1.0
		e.tonemap_exposure = 1.2
		e.fog_light_color = Color(0.11, 0.09, 0.17)
		e.fog_density = 0.008
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32, -35, 0)
	sun.light_color = Color(1.0, 0.92, 0.8)
	sun.light_energy = 1.35
	if snowy:
		sun.rotation_degrees = Vector3(-24, -48, 0)
		sun.light_color = Color(1.0, 0.84, 0.74)
		sun.light_energy = 1.05
	if city:
		sun.rotation_degrees = Vector3(-48, 30, 0)
		sun.light_color = Color(0.55, 0.68, 1.0)
		sun.light_energy = 0.4
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	sun.directional_shadow_blend_splits = true
	add_child(sun)
	Game.register_world(e, sun)


func build_checkpoint(cp: Dictionary) -> Dictionary:
	var fp: Vector3 = cp.flag_pos
	var metal := VX.pbr(Color(0.6, 0.62, 0.65), 0.3, 0.8)
	VX.add(self, VX.cyl_m(0.05, 0.06, 4.0, 8), metal, fp + Vector3(0, 2.0, 0))
	var flag := VX.add(self, VX.boxmesh(Vector3(1.3, 0.8, 0.03)), VX.pbr(Color(0.95, 0.45, 0.1), 0.8), fp + Vector3(0.7, 3.5, 0))
	var ring := VX.add(self, VX.torus_m(2.6, 2.8), VX.pbr(Color(1.0, 0.6, 0.15), 0.5, 0.0, 0.6), cp.pos + Vector3(0, -0.25, 0), Vector3.ZERO, Vector3(1, 0.05, 1))
	# ikmal sandigi
	var crate_pos: Vector3 = fp + Vector3(1.6, 0, 0)
	var cr := MapB.solid(self, Vector3(1.0, 0.6, 0.7), crate_pos + Vector3.UP * 0.3, VX.pbr(Color(0.22, 0.3, 0.18), 0.7, 0.2))
	VX.add(cr, VX.boxmesh(Vector3(0.3, 0.08, 0.02)), VX.pbr(Color(1, 1, 1), 0.5, 0.0, 1.5), Vector3(0, 0.05, 0.36))
	VX.add(cr, VX.boxmesh(Vector3(0.08, 0.3, 0.02)), VX.pbr(Color(1, 1, 1), 0.5, 0.0, 1.5), Vector3(0, 0.05, 0.36))
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.6, 2.0, 2.4)
	cs.shape = bs
	area.add_child(cs)
	area.position = crate_pos + Vector3.UP
	add_child(area)
	var d := {"z": cp.z, "name": cp.name, "pos": cp.pos, "flag": flag, "ring": ring, "reached": false, "supply_t": 0.0}
	area.body_entered.connect(func(b): _on_supply(b, d))
	return d


## Her kosuda silahlarin yeri degisir. Ilk kaide hafif, tepe yolundaki agir silah verir.
func randomize_weapons(list: Array) -> void:
	var first: int = [1, 2].pick_random()
	var hill: int = [4, 5].pick_random()
	var rest := range(1, PlayerS.SLOTS).filter(func(s): return s != first and s != hill)
	rest.append([3, 4, 5].pick_random())
	rest.shuffle()
	for pk in list:
		if pk.tool == 1:
			pk.tool = first
		elif pk == list[1]:
			pk.tool = hill
		else:
			pk.tool = rest.pop_back()


## Yerde duran, alinca yeni alet acan kaide
func build_pickup(pk: Dictionary) -> Dictionary:
	var slot: int = pk.tool
	var pos: Vector3 = pk.pos
	var n := Node3D.new()
	add_child(n)
	n.global_position = pos
	var stone := VX.tri(Color(0.5, 0.49, 0.47), 0.9, 0.5)
	VX.add(n, VX.cyl_m(0.55, 0.7, 0.8, 10), stone, Vector3(0, 0.4, 0))
	VX.add(n, VX.torus_m(0.55, 0.65), VX.pbr(Color(0.3, 0.9, 1.0), 0.3, 0.0, 1.5), Vector3(0, 0.82, 0))
	var model := Node3D.new()
	n.add_child(model)
	var tm := VX.weapon_model(slot)
	tm.scale = Vector3.ONE * 2.6
	model.add_child(tm)
	model.position.y = 1.4
	VX.add(n, VX.cyl_m(0.35, 0.35, 12.0, 12), VX.glow(Color(0.3, 0.9, 1.0), 0.5, 0.25), Vector3(0, 6.5, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := OmniLight3D.new()
	l.light_color = Color(0.4, 0.9, 1.0)
	l.light_energy = 1.5
	l.omni_range = 5.0
	l.position.y = 1.5
	n.add_child(l)
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 1.6
	cs.shape = sh
	cs.position.y = 1.0
	area.add_child(cs)
	n.add_child(area)
	var d := {"slot": slot, "node": n, "model": model}
	area.body_entered.connect(func(b): _on_pickup(b, d))
	return d


func _on_pickup(b, d: Dictionary) -> void:
	if b != player or not is_instance_valid(d.node):
		return
	if player.unlock(d.slot):
		hud.msg("Yeni silah: %s (%d tuşu)" % [HudS.NAMES[d.slot], d.slot + 1], 3.5)
	else:
		hud.msg("%s için mermi" % HudS.NAMES[d.slot], 2.5)
	Sfx.play("silah_al", -2.0)
	burst(d.node.global_position + Vector3.UP * 1.4, [Color(0.4, 0.9, 1.0), Color.WHITE], 24, true)
	d.node.queue_free()


func damage_number(pos: Vector3, n: float, cause: String, id: int) -> void:
	fx.number(pos, n, {"knock": Color(0.85, 1.0, 0.85), "shield": Color(1.0, 0.78, 0.2)}.get(cause, Color(1, 0.95, 0.6)), id)


func _on_supply(b, d: Dictionary) -> void:
	if b != player or d.supply_t > 0:
		return
	d.supply_t = 25.0
	player.heal(999.0)
	player.gain_ammo(0.5, true)
	Sfx.play("topla", -2.0, 0.85)
	hud.msg("İkmal alındı: can ve mermi.", 2.5)
	burst(d.pos + Vector3.UP, [Color(0.4, 1, 0.5), Color.WHITE], 16, true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		Game.goto("res://main.tscn")
	elif event.is_action_pressed("interact"):
		finale.try_board()
	elif event.is_action_pressed("ui_cancel") and not finale.flying:
		pause()
		get_viewport().set_input_as_handled()


## Pencere odagi kaybolunca oyuncu savunmasiz kalmasin
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not autotest and shot_dir == "" and is_node_ready():
		pause()


# ---------- Duraklatma ----------
func pause() -> void:
	if get_tree().paused or Game.loading:
		return
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var ui := MenuUI.new()
	ui.in_game = true
	ui.resume.connect(unpause.bind(ui))
	pause_layer.add_child(ui)


func unpause(ui: Control) -> void:
	ui.queue_free()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# ---------- 2. bolum ----------
## 1. bolumden gelen kosuyu kurar; dogrudan 2. bolume girildiyse baslangic takimi verir
func restore_run() -> void:
	if Game.level == 1 or autotest or shot_dir != "":
		return
	if Game.carry.is_empty():
		var picks := [[1, 2].pick_random(), [3, 4, 5].pick_random()]
		if Game.level == 3:
			picks.append(3 - picks[0])
		for s in picks:
			player.unlock(s)
		player.set_tool(0)
		choices = Game.level + 1
		choice_t = 1.2
		return
	var c: Dictionary = Game.carry
	for id in c.taken:
		apply_upgrade(id)
	player.unlocked = c.unlocked.duplicate()
	player.ammo = c.ammo.duplicate()
	player.ice_n = c.ice
	player.rage_n = c.rage
	player.health = player.max_health
	lives = c.lives
	hud.set_lives(lives)
	hud.set_unlocked(player.unlocked)
	hud.set_ammo(player)
	player.gain_ammo(0.5, true)


func save_run() -> void:
	Game.carry = {"taken": taken.duplicate(), "unlocked": player.unlocked.duplicate(), "ammo": player.ammo.duplicate(),
		"ice": player.ice_n, "rage": player.rage_n, "lives": max(lives, 0) + 1}


## Baslangictaki dusmus helikopter ve dumani
func build_wreck() -> void:
	var w: Node3D = finale.heli.duplicate()
	add_child(w)
	w.visible = true
	var x := MapB.px(MapB.Z_START + 4.0) - 8.5
	w.global_position = MapB.ground(x, MapB.Z_START + 5.0) + Vector3.UP * 0.9
	# sehirde dusmedi, yakitsiz indi
	w.rotation = Vector3(0.28, 0.7, 0.55) if Game.level == 2 else Vector3(0.0, 0.5, 0.06)
	if Game.level == 3:
		w.global_position.y += 1.2
	MapB.sphere_body(self, 2.0, w.global_position)
	for c in w.find_children("*", "Light3D", true, false):
		c.queue_free()
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = VX.soft_tex()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var q := QuadMesh.new()
	q.size = Vector2(2.4, 2.4)
	q.material = m
	var s := CPUParticles3D.new()
	s.mesh = q
	s.amount = 34
	s.lifetime = 4.0
	s.preprocess = 4.0
	s.direction = Vector3(0.3, 1, 0.1)
	s.spread = 12.0
	s.gravity = Vector3(0.5, 0.6, 0)
	s.initial_velocity_min = 1.5
	s.initial_velocity_max = 2.6
	s.scale_amount_min = 0.6
	s.scale_amount_max = 1.7
	var g := Gradient.new()
	g.set_color(0, Color(0.1, 0.1, 0.11, 0.85))
	g.set_color(1, Color(0.35, 0.36, 0.4, 0.0))
	s.color_ramp = g
	add_child(s)
	s.global_position = w.global_position + Vector3.UP * 1.2


## Gece caddesi icin el feneri
func build_torch() -> void:
	var t := SpotLight3D.new()
	t.light_color = Color(0.92, 0.96, 1.0)
	t.light_energy = 7.0
	# eldeki silahi yakmasin
	for mi in player.tools_root.find_children("*", "GeometryInstance3D", true, false):
		mi.layers = 2
	t.light_cull_mask = 1
	t.spot_range = 34.0
	t.spot_angle = 38.0
	t.spot_attenuation = 0.8
	t.position = Vector3(0.25, -0.15, 0)
	player.cam.add_child(t)


## Dagda kar, sehirde yagmur
func build_snowfall() -> void:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = VX.soft_tex()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1, 1, 1, 0.85)
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	q.material = m
	snowfall = GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(22, 1, 22)
	pm.direction = Vector3(0.35, -1, 0.15)
	pm.spread = 12.0
	pm.gravity = Vector3.ZERO
	pm.initial_velocity_min = 3.0
	pm.initial_velocity_max = 5.5
	pm.scale_min = 0.6
	pm.scale_max = 1.6
	snowfall.process_material = pm
	snowfall.draw_pass_1 = q
	snowfall.amount = 1600
	if Game.level == 3:
		q.size = Vector2(0.014, 0.75)
		m.albedo_color = Color(0.6, 0.72, 0.9, 0.35)
		m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		pm.direction = Vector3(0.06, -1, 0.03)
		pm.spread = 1.0
		pm.initial_velocity_min = 20.0
		pm.initial_velocity_max = 25.0
		pm.emission_box_extents = Vector3(17, 1, 17)
		snowfall.amount = 1300
	snowfall.lifetime = 4.5 if Game.level == 2 else 0.8
	snowfall.preprocess = snowfall.lifetime
	snowfall.local_coords = false
	snowfall.visibility_aabb = AABB(Vector3(-40, -30, -40), Vector3(80, 45, 80))
	add_child(snowfall)


# ---------- Ilerleme ----------
func progress() -> float:
	return clamp((MapB.Z_START - player.global_position.z) / (MapB.Z_START - MapB.Z_END), 0.0, 1.0)


func remaining_m() -> int:
	return int(max(0.0, player.global_position.z - MapB.Z_END) * 1.08)


func begin() -> void:
	started = true
	storm.active = true
	storm.place(player.global_position.z + storm.START_GAP)
	reset_spawns()
	hud.msg(Game.info().go, 3.0)
	run_difficulty = Game.values.difficulty
	if recording():
		Game.run_started()


func reset_spawns() -> void:
	front_z = player.global_position.z - 2.0
	pack_z = player.global_position.z - 34.0
	spawn_t = 4.0


func recording() -> bool:
	return not autotest and shot_dir == ""


func next_target() -> Dictionary:
	for cp in checkpoints:
		if not cp.reached:
			return {"name": cp.name, "pos": cp.pos}
	return {"name": "Tahliye", "pos": info.finish}


func alive_count() -> int:
	return get_tree().get_nodes_in_group("creatures").size()


func _process(delta: float) -> void:
	time += delta
	for l in info.fires:
		l.light_energy = 2.2 + randf() * 0.8
	for cp in checkpoints:
		cp.supply_t = max(0.0, cp.supply_t - delta)
		cp.flag.rotation.y = sin(time * 2.0 + cp.z) * 0.15
	beacon.get_node("light").light_energy = 2.0 + sin(time * 4.0) * 1.5

	var pz: float = player.global_position.z
	player.water_y = MapB.water_y(pz)
	player.on_ice = MapB.ice_at(player.global_position.x, pz)
	if MapB.fell(player.global_position) and not player.dead:
		hud.msg("Düştün!", 2.0)
		player_fell()
	if snowfall:
		var eye := get_viewport().get_camera_3d()
		snowfall.global_position = eye.global_position + Vector3(0, 11, 0) - eye.global_basis.z * 8.0
		snowfall.emitting = MapB.canyon(pz) < (0.5 if Game.level == 2 else 0.95)
		if Game.level == 3:
			Sfx.loop("yagmur", -26.0 if MapB.canyon(pz) > 0.95 else -14.0)
	for pk in pickups:
		if is_instance_valid(pk.node):
			pk.model.rotation.y = time * 1.5
			pk.model.position.y = 1.4 + sin(time * 2.0) * 0.12
	if not started and pz < MapB.Z_START - 12.0:
		begin()
	if started and not finished:
		run_time += delta
		for cp in checkpoints:
			if not cp.reached and pz < cp.z:
				cp.reached = true
				respawn_pos = cp.pos
				cp.ring.visible = false
				hud.msg("Kontrol noktası: %s" % cp.name, 3.0)
				Sfx.play("kontrol", -2.0)
				choices += 1
				choice_t = 0.7
				burst(cp.pos + Vector3.UP, [Color(1, 0.6, 0.15), Color.WHITE], 20, true)
		if not respawning and shot_dir == "" and not finale.active:
			spawn_tick(delta)
		var f: Vector3 = info.finish
		if not finale.active and not player.dead and Vector2(player.global_position.x - f.x, pz - f.z).length() < 12.0:
			finale.start()
	if choices > 0 and not finished and not player.dead and not respawning:
		choice_t -= delta
		if choice_t <= 0.0:
			offer_upgrade()
	if not finished:
		hud.set_objective(finale.status() if finale.active else "HEDEF: Helikoptere ulaş")
		hud.set_storm(storm.active, storm.gap(), clamp((MapB.Z_START - storm.z) / (MapB.Z_START - MapB.Z_END), 0.0, 1.0))
		hud.set_boss(finale.boss.hp / finale.boss.max_hp if finale.boss_alive() else -1.0)
		# gerilim: yaratik kalabaligi, yakin firtina ya da final
		var tense: float = clamp(alive_count() / 7.0 * 0.6 + clamp(1.0 - storm.gap() / 40.0, 0.0, 1.0) * 0.6, 0.0, 1.0)
		Sfx.loop("gerilim", (-9.0 if finale.active else lerp(-34.0, -11.0, tense)) if started else -60.0)
	hud.set_progress(progress(), remaining_m(), run_time)
	if autotest:
		run_autotest(delta)
	if shot_dir != "":
		run_shots()


func _physics_process(delta: float) -> void:
	update_bolts(delta)
	update_shots(delta)
	update_rocks(delta)


# ---------- Yaratik dogurma ----------
func pick_kind() -> String:
	var total := 0
	var weights: Dictionary = [WEIGHTS, WEIGHTS_SNOW, WEIGHTS_CITY][Game.level - 1]
	for k in weights:
		total += weights[k]
	var r := randi() % total
	for k in weights:
		r -= weights[k]
		if r < 0:
			# ayni anda ikiden fazla Doktur Bocegi bagirmasin
			if k == "bocek" and count_kind("bocek") >= 2:
				return ["zip", "penguen", "kopek"][Game.level - 1]
			return k
	return "zip"


## 2. bolume guclenmis gelinir, yaratiklar da ona gore
func level_hp() -> float:
	if Game.level == 1:
		return 1.0
	# 1. bolumden butun silahlarla gelen daha guclu
	if Game.level == 3:
		return 2.1 if Game.carry.is_empty() else 2.6
	return 1.6 if Game.carry.is_empty() else 1.9


func level_dmg() -> float:
	if Game.level == 1:
		return 1.0
	if Game.level == 3:
		return 1.4 if Game.carry.is_empty() else 1.5
	return 1.35 if Game.carry.is_empty() else 1.55


func count_elite(e: String) -> int:
	return get_tree().get_nodes_in_group("creatures").filter(func(c): return c.elite == e).size()


func pick_elite(chance: float) -> String:
	if randf() > chance:
		return ""
	if randf() < 0.65:
		return "kalkan" if count_elite("kalkan") < 2 else ""
	return "coban" if count_elite("coban") < 1 else ""


func count_kind(k: String) -> int:
	return get_tree().get_nodes_in_group("creatures").filter(func(c): return c.kind == k).size()


## Oyuncunun dibine giren yaratiklar kosmasini zorlastirir (0-1)
func crowding() -> float:
	var n := 0.0
	for c in get_tree().get_nodes_in_group("creatures"):
		if c.state != CreatureS.RISE and c.state != CreatureS.FROZEN and c.center().distance_to(player.global_position + Vector3.UP) < 2.6 * c.bs:
			n += 0.6
	return min(n, 1.0)


const EVERY_M := 12.5   # yolda her bu kadar metrede bir yaratik
const PACK_M := 68.0    # her bu kadar metrede yolu kesen bir suru


func spawn_tick(delta: float) -> void:
	var p := progress()
	var pz: float = player.global_position.z
	hp_mult = (1.0 + p * 0.3) * Game.hp_scale() * level_hp()
	# 1) kat edilen yola gore: hizli kosan da ayni sayida yaratikla karsilasir
	if pz < front_z and alive_count() < 12:
		front_z = pz - EVERY_M * [1.0, 0.85, 0.75][Game.level - 1] * randf_range(0.8, 1.2) * lerp(1.15, 0.85, p)
		if not met_bocek and p > 0.06:
			met_bocek = spawn_ahead("bocek", 0.0)
		else:
			spawn_ahead(pick_kind(), randf_range(-3.5, 3.5), 0.0, pick_elite(0.08 + p * 0.14))
	# 2) yolu bastan basa kesen suru
	if pz < pack_z:
		pack_z = pz - PACK_M
		var n: int = 2 + min(Game.level, 2) + int(p * 2.0)
		var z := pz - 36.0
		for i in n:
			spawn_ahead(PACK[Game.level].pick_random(), (i - (n - 1) * 0.5) * 2.4, z)
		# her surunun bir seckini var: sirayla Kalkanli onde, Coban arkada
		pack_n += 1
		if pack_n % 2 == 1:
			spawn_ahead(PACK_SHIELD[Game.level].pick_random(), 0.0, z + 2.5, "kalkan")
		else:
			spawn_ahead("orm", 0.0, z - 5.0, "coban")
		if hud.msg_t < 2.0:
			hud.msg("Yolu kestiler!", 2.0)
	# 3) oyalanana da rahat yok
	spawn_t -= delta
	if spawn_t <= 0 and alive_count() < int(lerp(3.0, 5.0, p)):
		spawn_ahead(pick_kind(), randf_range(-5.0, 5.0))
		spawn_t = lerp(4.5, 3.0, p) * randf_range(0.7, 1.3)
	# cok geride kalanlari kaldir
	for c in get_tree().get_nodes_in_group("creatures"):
		if not c.boss and c.global_position.z - pz > 50.0:
			despawn(c)


## Yolun ustunde, oyuncunun onunde dogurur. off: yol ortasindan yana kayma, at_z: 0 ise kendisi secer
func spawn_ahead(kind: String, off: float, at_z := 0.0, elite := "") -> bool:
	if elite == "coban":
		kind = "orm"
	var pp: Vector3 = player.global_position
	var lead: float = clamp(-player.velocity.z, 0.0, 10.0) * 0.8
	var space := get_world_3d().direct_space_state
	var probe := PhysicsShapeQueryParameters3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.8
	probe.shape = sph
	probe.collision_mask = 1
	# catalda oyuncu hangi koldaysa orada; henuz ayrilmadiysa rastgele
	var hill: bool = randf() < 0.5
	if MapB.has_branch(pp.z):
		hill = absf(pp.x - MapB.pxb(pp.z)) < absf(pp.x - MapB.px(pp.z))
	for attempt in 16:
		var z: float = (at_z if at_z != 0.0 else pp.z - randf_range(24.0, 36.0) - lead) - attempt * 0.9
		if z < MapB.Z_END + 14.0:
			return false
		if MapB.near_water(z, 1.0):
			continue
		var x := (MapB.pxb(z) if hill else MapB.px(z)) + off * (1.0 if attempt < 8 else 0.4)
		var pos := MapB.ground(x, z)
		if pos.distance_to(pp) < 18.0 or MapB.normal_at(x, z).y < 0.75:
			continue
		probe.transform = Transform3D(Basis(), pos + Vector3.UP * 1.1)
		if not space.intersect_shape(probe, 1).is_empty():
			continue
		spawn_creature(kind, pos + Vector3.UP * 0.1, false, false, elite)
		burst(pos + Vector3.UP * 0.2, [Color(0.35, 0.27, 0.18), Color(0.25, 0.2, 0.14)], 24)
		dust(pos)
		if elite != "" and not met_elite.has(elite):
			met_elite[elite] = true
			hud.msg("KALKANLI! Önce altın kalkanını kır. Donmaz, savrulmaz." if elite == "kalkan" else "ÇOBAN! Yaratıkları iyileştiriyor, önce onu vur.", 4.0)
		elif elite != "":
			hud.msg("%s %s!" % ["Kalkanlı" if elite == "kalkan" else "Çoban", direction_word(pos)], 1.8)
		elif at_z == 0.0 and hud.msg_t < 1.0:
			hud.msg("%s %s!" % [CreatureS.DATA[kind].name, direction_word(pos)], 1.8)
		return true
	return false


func direction_word(pos: Vector3) -> String:
	var local: Vector3 = player.global_transform.basis.inverse() * (pos - player.global_position)
	var a := rad_to_deg(atan2(local.x, -local.z))
	if absf(a) < 45.0:
		return "önünde belirdi"
	if absf(a) > 135.0:
		return "arkanda belirdi"
	return "sağında belirdi" if a > 0 else "solunda belirdi"


## Finalde pistin cevresinden, her yonden
func spawn_ring(around: Vector3) -> void:
	for attempt in 24:
		var a := randf() * TAU
		var r := randf_range(17.0, 26.0)
		var x := around.x + cos(a) * r
		var z := around.z + sin(a) * r
		if z > storm.z - 4.0 or MapB.normal_at(x, z).y < 0.72:
			continue
		var pos := MapB.ground(x, z)
		if pos.distance_to(player.global_position) < 11.0:
			continue
		hp_mult = 1.2 * Game.hp_scale() * level_hp()
		var e := pick_elite(0.2)
		spawn_creature("orm" if e == "coban" else pick_kind(), pos + Vector3.UP * 0.1, false, false, e)
		dust(pos)
		return


func spawn_boss() -> Node3D:
	var f: Vector3 = info.finish
	var pos := MapB.ground(f.x, f.z - 13.0)
	# sehirde yol daha zor, boss gorece hafif
	hp_mult = 1.2 * Game.hp_scale() * level_hp() * (0.62 if Game.level == 3 else 1.0)
	spawn_creature(Game.info().boss_kind, pos + Vector3.UP * 0.2, false, true)
	for i in 3:
		dust(pos + Vector3(randf_range(-2, 2), 0.5, randf_range(-2, 2)))
	Sfx.at(Game.info().roar, pos, 6.0)
	hud.banner(Game.info().boss, "Yenersen helikopter hemen iner", Color("ff8a3c"))
	hud.banner_fade(3.0)
	return last_spawned


var last_spawned


func spawn_creature(kind: String, pos: Vector3, small := false, boss := false, elite := "") -> void:
	var c = CreatureS.new()
	c.kind = kind
	c.small = small
	c.boss = boss
	c.elite = elite
	last_spawned = c
	c.skip_rise = small
	c.main = self
	c.player = player
	c.position = pos
	if small:
		pending_splits = max(0, pending_splits - 1)
	add_child(c)
	if not small:
		Sfx.at("dogus", pos, -5.0, clamp(c.voice(), 0.6, 1.4))


func despawn(c) -> void:
	c.dead = true
	c.remove_from_group("creatures")
	c.queue_free()


func on_creature_died(c, _cause: String) -> void:
	kills += 1
	player.charge(0.5 if c.small else (1.5 if c.elite != "" else 1.0))
	if not player.dead:
		player.heal(player.leech)
	if c.boss:
		Sfx.at("patlama", c.global_position, 6.0, 0.7)
		finale.on_boss_dead()
		for i in 4:
			drops.spawn(c.global_position + Vector3(randf_range(-2, 2), 0.7, randf_range(-2, 2)), "ammo")
		return
	if c.elite != "":
		drops.spawn(c.global_position + Vector3(0.6, 0.6, 0.0), "ammo")
	var r := randf() * (2.0 if c.small else 1.0)
	var pos: Vector3 = c.global_position + Vector3.UP * (0.0 if c.fly else 0.6)
	# Doktur Bocegi hep can birakir: aradigi doktur belki de sensin
	if r < 0.1 or c.kind == "bocek":
		drops.spawn(pos, "heart")
	elif r < 0.46 and player.needs_ammo():
		drops.spawn(pos, "ammo")


func on_hit(killed: bool) -> void:
	hud.hit(killed)
	Sfx.play("isabet", -8.0, 1.0 if not killed else 1.4)


func clear_creatures() -> void:
	for c in get_tree().get_nodes_in_group("creatures"):
		despawn(c)
	for b in bolts:
		b.queue_free()
	bolts.clear()
	for s in shots:
		s.node.queue_free()
	shots.clear()
	for r in rocks:
		r.node.queue_free()
		r.mark.queue_free()
	rocks.clear()


# ---------- Olum / kazanma ----------
func player_died() -> void:
	if respawning or finished:
		return
	respawning = true
	deaths += 1
	lives -= 1
	Sfx.play("kaybet", -4.0)
	if lives < 0:
		hud.banner("YENİLDİN!", "", Color("ff4d4d"))
		await get_tree().create_timer(1.8, false).timeout
		hud.banner("", "")
		end_run(false)
		return
	hud.set_lives(lives)
	hud.banner("YENİLDİN!", "Kontrol noktasından devam... Kalan yedek can: %d" % lives, Color("ff4d4d"))
	await get_tree().create_timer(2.5, false).timeout
	clear_creatures()
	finale.reset()
	player.respawn(respawn_pos)
	storm.place(respawn_pos.z + 60.0)
	reset_spawns()
	hud.banner("", "")
	respawning = false


func player_fell() -> void:
	player.damage(9999, true)


func win() -> void:
	if finished:
		return
	finished = true
	Sfx.play("kazan")
	if autotest:
		print("AUTOTEST: tahliye basarili, sure=%.1f olum=%d kills=%d" % [run_time, deaths, kills])


func end_run(won: bool) -> void:
	if run_over:
		return
	run_over = true
	hud.visible = false
	if autotest:
		return
	finished = true
	clear_creatures()
	Sfx.quiet()
	Sfx.loop("muzik", -14.0)
	if won:
		Sfx.loop("heli", -20.0)
	var ui := EndUI.new()
	ui.won = won
	ui.rows = [
		["Zorluk", ["Kolay", "Normal", "Zor"][run_difficulty]],
		["Süre", Game.clock(run_time)],
		["Durdurulan yaratık", str(kills)],
		["Kalan yedek can", str(max(lives, 0))],
	]
	if not won:
		ui.rows[1] = ["Katedilen yol", "%%%d" % int(progress() * 100.0)]
	if recording():
		ui.broken = Game.run_ended(run_difficulty, won, run_time, kills)
	if won and Game.level < 3:
		save_run()
		ui.next = true
	open_overlay(ui)


# ---------- Yetenekler ----------
func ice_blast(pos: Vector3, radius: float, sec: float) -> void:
	for c in get_tree().get_nodes_in_group("creatures"):
		if c.center().distance_to(pos) < radius * (1.0 if not c.boss else 1.2):
			c.take_damage(20.0, "ice")
			if not c.dead:
				c.freeze(sec * (0.4 if c.boss else 1.0), false)
	var col := Color(0.45, 0.85, 1.0)
	Sfx.play("buz", 0.0)
	var ring := VX.add(self, VX.torus_m(0.42, 0.5), VX.glow(col, 2.0, 0.8), pos + Vector3.UP * 0.3, Vector3.ZERO, Vector3(1, 1, 1))
	var tw := create_tween()
	tw.tween_property(ring, "scale", Vector3(radius * 2.0, 3.0, radius * 2.0), 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_callback(ring.queue_free)
	for i in 10:
		var a := i * TAU / 10.0
		burst(pos + Vector3(cos(a) * 3.5, 0.4, sin(a) * 3.5), [Color(0.75, 0.95, 1.0), Color.WHITE], 14, true)
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 8.0
	l.omni_range = radius * 1.6
	add_child(l)
	l.global_position = pos + Vector3.UP * 2.0
	create_tween().tween_property(l, "light_energy", 0.0, 0.6).finished.connect(l.queue_free)


## Ofke'nin acilisi: zaman yavaslar, patlama cevreyi supurur
func rage_start(pos: Vector3) -> void:
	Sfx.play("ofke", 3.0)
	Sfx.play("patlama", 0.0, 0.6)
	Sfx.loop("ofke_dongu", -3.0)
	hud.rage_flash = 0.85
	hud.banner("ÖFKE!", "", Color("ffb02e"))
	hud.banner_fade(1.6)
	for c in get_tree().get_nodes_in_group("creatures"):
		var to: Vector3 = c.global_position - pos
		if to.length() < 13.0:
			c.take_damage(50.0, "boom")
			if not c.dead and not c.boss:
				to.y = 0.0
				c.knock(to.normalized() * 15.0 + Vector3.UP * 8.0, 1.2, false, 15.0)
	var col := Color(1.0, 0.45, 0.1)
	for i in 3:
		var ring := VX.add(self, VX.torus_m(0.46, 0.5), VX.glow(col, 1.1, 0.7), pos + Vector3.UP * (0.15 + i * 0.5), Vector3.ZERO, Vector3.ONE)
		var tw := create_tween()
		tw.tween_property(ring, "scale", Vector3(28.0 - i * 5.0, 1.2, 28.0 - i * 5.0), 0.5 + i * 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_callback(ring.queue_free)
	for i in 12:
		var a := i * TAU / 12.0
		burst(pos + Vector3(cos(a) * 3.0, 0.5, sin(a) * 3.0), [col, Color(1, 0.85, 0.4), Color(1, 0.2, 0.05)], 22, true)
		dust(pos + Vector3(cos(a) * 5.0, 0.0, sin(a) * 5.0))
	Engine.time_scale = 0.22
	get_tree().create_timer(0.5, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)


func rage_end(n: int) -> void:
	Sfx.loop("ofke_dongu", -60.0)
	Sfx.play("ofke_bit", -2.0)
	hud.rage_combo(0)
	if n > 0:
		hud.msg("Öfke bitti: %d yaratık" % n, 2.5)


## Ofke sirasinda her atis kucuk bir patlama yapar
func rage_hit(pos: Vector3, direct, dmg: float) -> void:
	for c in get_tree().get_nodes_in_group("creatures"):
		if c != direct and c.center().distance_to(pos) < 2.8 * c.bs:
			c.take_damage(dmg, "boom")
	burst(pos, [Color(1.0, 0.5, 0.1), Color(1, 0.9, 0.5), Color(1, 0.2, 0.05)], 16, true)
	Sfx.at("patlama", pos, -10.0, 1.9)


# ---------- Kaya Kral'in firlattigi kaya ----------
var rocks := []


## Hedefin ustune kavisli kaya. Duseceği yer onceden kizil halkayla gosterilir
func throw_rock(from: Vector3, target: Vector3, dmg: int) -> void:
	var sec := 1.15
	var land := target
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(target + Vector3.UP * 4.0, target + Vector3.DOWN * 20.0, 1))
	if hit:
		land = hit.position
	var snowy := Game.level == 2
	var n := VX.add(self, VX.rock_mesh(randi() % 4), VX.tri(Color(0.42, 0.39, 0.36) if not snowy else Color(0.9, 0.95, 1.0), 0.95, 0.6), from, Vector3.ZERO, Vector3.ONE * (0.75 if not snowy else 1.0))
	if Game.level == 3:
		# Demir Dev araba firlatir
		n.mesh = load("res://scripts/city.gd").car_mesh(randi())
		n.material_override = null
		n.scale = Vector3.ONE * 0.8
	VX.add(n, VX.sphere_m(0.7, 10, 6), VX.pbr(Color(1.0, 0.42, 0.08) if not snowy else Color(0.35, 0.8, 1.0), 0.5, 0.0, 3.0))
	var mark := VX.add(self, VX.torus_m(0.86, 1.0), VX.glow(Color(1.0, 0.2, 0.05), 1.6, 0.8), land + Vector3.UP * 0.12, Vector3.ZERO, Vector3(3.2, 0.4, 3.2))
	var vel := (land - from) / sec + Vector3.UP * 0.5 * 22.0 * sec
	rocks.append({"node": n, "mark": mark, "vel": vel, "left": sec, "land": land, "dmg": dmg})
	Sfx.at("atil", from, 2.0, 0.5)


func update_rocks(delta: float) -> void:
	for i in range(rocks.size() - 1, -1, -1):
		var r: Dictionary = rocks[i]
		r.vel += Vector3.DOWN * 22.0 * delta
		r.node.global_position += r.vel * delta
		r.node.rotation += Vector3(5, 3, 1) * delta
		r.left -= delta
		r.mark.scale = Vector3(1, 0.12, 1) * (3.2 * (0.35 + 0.65 * clamp(1.0 - r.left / 1.15, 0.0, 1.0)))
		if r.left <= 0.0:
			shockwave(r.land, 3.3, r.dmg)
			burst(r.land + Vector3.UP * 0.4, [Color(1.0, 0.45, 0.1), Color(0.4, 0.36, 0.32)] if Game.level != 2 else [Color.WHITE, Color(0.6, 0.85, 1.0)], 30)
			player.shake = max(player.shake, 0.7 - player.global_position.distance_to(r.land) * 0.03)
			r.node.queue_free()
			r.mark.queue_free()
			rocks.remove_at(i)


## Kaya Kral'in cani yariya inince
func boss_phase2(b) -> void:
	Sfx.at("kral", b.global_position, 9.0, 1.15)
	hud.banner(Game.info().boss + " ÇILDIRDI!", "", Color("ff4d1a"))
	hud.banner_fade(2.2)
	player.shake = 1.0
	shockwave(b.global_position, 7.0, 10)
	for i in 3:
		spawn_ring(info.finish)


## Ofke: dibine giren yaratiklara carpip savurur
func ram(pos: Vector3, radius: float) -> void:
	for c in get_tree().get_nodes_in_group("creatures"):
		if c.state == CreatureS.KNOCK or c.center().distance_to(pos + Vector3.UP) > radius * c.bs:
			continue
		c.take_damage(30.0, "boom")
		burst(c.center(), [Color(1.0, 0.7, 0.2), Color.WHITE], 10, true)
		if not c.dead and not c.boss:
			var away: Vector3 = c.global_position - pos
			away.y = 0.0
			c.knock(away.normalized() * 12.0 + Vector3.UP * 6.0, 0.9, false)
		Sfx.at("yere_vur", c.global_position, -4.0, 1.4)


# ---------- Guclendirme ----------
func open_overlay(ui: Control) -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	pause_layer.add_child(ui)


func offer_upgrade() -> void:
	choices -= 1
	choice_t = 0.7
	var pool := UPGRADES.filter(func(u): return not u.id in taken)
	if not (player.unlocked[3] or player.unlocked[4] or player.unlocked[5]):
		pool = pool.filter(func(u): return u.id != "aoe")
	pool.shuffle()
	if autotest:
		apply_upgrade(pool[0].id)
		return
	var ui := UpgradeUI.new()
	ui.options = pool.slice(0, 3)
	ui.chosen.connect(func(id: String):
		apply_upgrade(id)
		unpause(ui))
	open_overlay(ui)


func apply_upgrade(id: String) -> void:
	taken.append(id)
	match id:
		"dmg": player.dmg_mult *= 1.25
		"rate": player.rate_mult *= 1.2
		"hp":
			player.max_health += 30.0
			player.heal(999.0)
		"speed": player.speed_mult *= 1.12
		"stam":
			player.max_stamina *= 1.5
			player.stamina = player.max_stamina
		"regen": player.regen_mult *= 2.0
		"ammo":
			player.ammo_mult *= 1.5
			player.gain_ammo(9.0, true)
		"aoe": player.aoe_mult *= 1.3
		"leech": player.leech += 4.0
		"charge": player.charge_mult *= 1.4
		"life":
			lives += 1
			hud.set_lives(lives)


# ---------- Oyuncu mermileri ve patlamalar ----------
var shots := []


func projectile(from: Vector3, vel: Vector3, grav: bool, dmg: float, aoe: float, col: Color) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = from
	VX.add(n, VX.sphere_m(0.09 if grav else 0.13, 10, 6), VX.pbr(col, 0.3, 0.0, 6.0))
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 2.0
	l.omni_range = 4.0
	n.add_child(l)
	var trail := CPUParticles3D.new()
	trail.mesh = fx.mesh_glow
	trail.amount = 30
	trail.lifetime = 0.35
	trail.local_coords = false
	trail.gravity = Vector3.ZERO
	trail.spread = 180.0
	trail.initial_velocity_min = 0.2
	trail.initial_velocity_max = 0.8
	trail.color = col
	n.add_child(trail)
	shots.append({"node": n, "vel": vel, "grav": grav, "dmg": dmg, "aoe": aoe, "col": col, "life": 4.0})


func update_shots(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	for i in range(shots.size() - 1, -1, -1):
		var s: Dictionary = shots[i]
		var n: Node3D = s.node
		if s.grav:
			s.vel += Vector3.DOWN * 14.0 * delta
		var a := n.global_position
		var b: Vector3 = a + s.vel * delta
		s.life -= delta
		var q := PhysicsRayQueryParameters3D.create(a, b, 1 | 4)
		q.exclude = [player.get_rid()]
		var hit := space.intersect_ray(q)
		if hit or s.life <= 0:
			var p: Vector3 = hit.position if hit else a
			explode(p, s.dmg, s.aoe, s.col)
			n.queue_free()
			shots.remove_at(i)
		else:
			n.global_position = b


## Alan hasari: yaricap icindeki tum yaratiklara uzakliga gore azalan hasar ve itme
func explode(pos: Vector3, dmg: float, radius: float, col: Color) -> void:
	Sfx.at("patlama", pos, 4.0, clamp(6.0 / radius, 0.8, 1.4))
	for c in get_tree().get_nodes_in_group("creatures"):
		var to: Vector3 = c.center() - pos
		var dist := to.length()
		if dist < radius:
			var k := 1.0 - 0.6 * dist / radius
			c.take_damage(dmg * k, "boom")
			if not c.dead and c.kind != "kaya":
				var dir := Vector3(to.x, 0, to.z).normalized() if dist > 0.1 else Vector3.FORWARD
				c.knock(dir * 7.0 * k + Vector3.UP * 5.0 * k, 0.8, false)
	var ring := VX.add(self, VX.torus_m(0.3, 0.5), VX.glow(col, 1.5, 0.8), pos + Vector3.UP * 0.1, Vector3.ZERO, Vector3(1, 0.3, 1))
	var tw := create_tween()
	tw.tween_property(ring, "scale", Vector3(radius * 2.0, 0.3, radius * 2.0), 0.25)
	tw.tween_callback(ring.queue_free)
	var ball := VX.add(self, VX.sphere_m(1.0, 16, 8), VX.glow(col, 2.0, 0.7), pos, Vector3.ZERO, Vector3.ONE * 0.3)
	var tw2 := create_tween()
	tw2.set_parallel(true)
	tw2.tween_property(ball, "scale", Vector3.ONE * radius * 0.7, 0.18)
	tw2.chain().tween_callback(ball.queue_free)
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 6.0
	l.omni_range = radius * 3.0
	add_child(l)
	l.global_position = pos + Vector3.UP
	create_tween().tween_property(l, "light_energy", 0.0, 0.4).finished.connect(l.queue_free)
	burst(pos, [col, Color(1, 0.9, 0.6), Color(0.3, 0.27, 0.22)], 36, true)
	dust(pos)
	var dpl: float = player.global_position.distance_to(pos)
	if dpl < 12.0:
		player.head.rotation.z = randf_range(-0.04, 0.04) * (12.0 - dpl) / 12.0
		create_tween().tween_property(player.head, "rotation:z", 0.0, 0.3)

# ---------- Mermiler (Catirti lazeri) ve yere vurma ----------
func bolt(from: Vector3, dir: Vector3, dmg: int, icy := false) -> void:
	Sfx.at("lazer", from)
	var n := Node3D.new()
	add_child(n)
	n.global_position = from
	n.look_at(from + dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT)
	VX.add(n, VX.capsule_m(0.05, 0.6), VX.pbr(Color(1.0, 0.15, 0.08) if not icy else Color(0.3, 0.8, 1.0), 0.3, 0.0, 8.0), Vector3.ZERO, Vector3(PI / 2, 0, 0))
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.2, 0.1) if not icy else Color(0.3, 0.8, 1.0)
	l.light_energy = 1.5
	l.omni_range = 3.0
	n.add_child(l)
	n.set_meta("dir", dir)
	n.set_meta("dmg", dmg)
	n.set_meta("icy", icy)
	n.set_meta("life", 2.0)
	bolts.append(n)


func update_bolts(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	for i in range(bolts.size() - 1, -1, -1):
		var n: Node3D = bolts[i]
		var dir: Vector3 = n.get_meta("dir")
		var a := n.global_position
		var b := a + dir * 24.0 * delta
		var life: float = n.get_meta("life") - delta
		n.set_meta("life", life)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
		var chest: Vector3 = player.global_position + Vector3.UP * 1.1
		var closest := Geometry3D.get_closest_point_to_segment(chest, a, b)
		if closest.distance_to(chest) < 0.55 and not player.dead:
			if n.get_meta("icy") and player.rage_t <= 0.0 and player.dash_safe <= 0.0:
				player.cold_t = 1.6
				hud.msg("Dondun, yavaşladın!", 1.2)
			player.damage(n.get_meta("dmg"))
			burst(closest, [Color(1, 0.3, 0.1) if not n.get_meta("icy") else Color(0.6, 0.9, 1.0)], 8, true)
			n.queue_free()
			bolts.remove_at(i)
		elif hit or life <= 0:
			if hit:
				burst(hit.position, [Color(1, 0.4, 0.1), Color(1, 0.8, 0.4)], 8, true)
			n.queue_free()
			bolts.remove_at(i)
		else:
			n.global_position = b


## Bombaci patlamasi: yakindaki yaratiklari da yakar. dmg 0 ise oyuncuya zarar vermez (uzaktan vurulmus)
func bot_blast(pos: Vector3, dmg: int) -> void:
	explode(pos, 55.0 * level_hp(), 4.2, Color(1.0, 0.5, 0.12))
	if dmg > 0:
		shockwave(pos, 3.8, dmg)


func shockwave(pos: Vector3, radius: float, dmg: int) -> void:
	Sfx.at("yere_vur", pos, 3.0, clamp(4.0 / radius, 0.6, 1.1))
	var ring := VX.add(self, VX.torus_m(0.3, 0.5), VX.glow(Color(1.0, 0.6, 0.2), 1.5, 0.8), pos + Vector3.UP * 0.15, Vector3.ZERO, Vector3(1, 0.3, 1))
	var tw := create_tween()
	tw.tween_property(ring, "scale", Vector3(radius * 2.2, 0.3, radius * 2.2), 0.3)
	tw.tween_callback(ring.queue_free)
	burst(pos + Vector3.UP * 0.2, [Color(0.4, 0.33, 0.25), Color(0.3, 0.25, 0.2)], 26)
	if player.global_position.distance_to(pos) < radius and not player.dead:
		player.damage(dmg)
		player.velocity += (player.global_position - pos).normalized() * 8.0 + Vector3.UP * 4.0


# ---------- Efektler (havuz: fx.gd) ----------
func beam(a: Vector3, b: Vector3, col: Color, life := 0.1) -> void:
	fx.beam(a, b, col, life)


func burst(pos: Vector3, cols: Array, n: int, glow := false) -> void:
	fx.burst(pos, cols, n, glow)


func dust(pos: Vector3) -> void:
	fx.dust(pos)


# ---------- Otomatik test ve ekran goruntusu ----------
func run_autotest(delta: float) -> void:
	at_t -= delta
	if at_t > 0:
		return
	at_t = 0.4
	at_n += 1
	player.health = 100.0
	if at_n % 10 == 0 and not finished and not finale.active:
		# oyuncuyu yol boyunca ilerlet
		var z: float = player.global_position.z - 12.0
		if absf(z - MapB.RAVINE_Z) < 9.0:
			z = MapB.RAVINE_Z - 10.0
		player.global_position = MapB.ground(MapB.px(z), z) + Vector3.UP * 1.0
	elif at_n % 10 == 0 and finale.active:
		player.global_position = info.finish + Vector3(0, 1, 4)
		finale.try_board()
	player.set_tool((at_n / 3) % PlayerS.SLOTS)
	var cs := get_tree().get_nodes_in_group("creatures")
	if cs.size() > 0:
		var c = cs[randi() % cs.size()]
		var to: Vector3 = c.global_position + Vector3.UP - player.cam.global_position
		player.rotation.y = atan2(-to.x, -to.z)
		player.head.rotation.x = 0.0
	player.cooldown = 0.0
	player.fire()
	if at_n % 25 == 0:
		print("AUTOTEST t=%.1f z=%.0f firtina=%.0f alive=%d kills=%d deaths=%d mermi=%s esya=%d final=%.0f al=%s" % [time, player.global_position.z, storm.gap(), alive_count(), kills, deaths, player.ammo, drops.items.size(), finale.left, taken])

var _shot_i := -1
func run_shots() -> void:
	var views := [
		[MapB.Z_START - 2.0, 0.0, -0.05, 0],
		[150.0, 0.0, -0.02, 0],
		[180.0, 0.5, -0.12, 1],
		[-5.0, 0.0, -0.15, 2],
		[-174.0, 0.0, -0.15, 0],
		[-140.0, 0.0, -0.05, 3],
		[120.0, 0.0, -0.12, 0],
	]
	var idx := int((time - 3.0) / 3.0)
	if idx < 0:
		return
	if idx >= views.size():
		get_tree().quit()
		return
	if idx != _shot_i:
		_shot_i = idx
		var v: Array = views[idx]
		var z: float = v[0]
		player.global_position = MapB.ground(MapB.px(z), z) + Vector3.UP * 0.5
		player.rotation.y = atan2(-(MapB.px(z - 10.0) - MapB.px(z)), 10.0) + v[1]
		player.head.rotation.x = v[2]
		player.set_tool(v[3])
		clear_creatures()
		if idx == views.size() - 1:
			var ks := ["zip", "bot", "viz", "kaya", "kiv", "orm"]
			var f: Vector3 = -player.global_transform.basis.z
			var r: Vector3 = player.global_transform.basis.x
			for i in 6:
				var pos: Vector3 = player.global_position + f * 6.5 + r * (i - 2.5) * 1.9
				pos = MapB.ground(pos.x, pos.z)
				spawn_creature(ks[i], pos, false)
			for c in get_tree().get_nodes_in_group("creatures"):
				c.state = CreatureS.WALK
				c.body.position.y = 0
				c.take_damage(c.max_hp * randf_range(0.2, 0.6), "hit")
		elif idx >= 1:
			for i in 3:
				var f2: Vector3 = -player.global_transform.basis.z
				var pos2: Vector3 = player.global_position + f2 * (9.0 + i * 4.0) + player.global_transform.basis.x * (i - 1) * 3.0
				spawn_creature(pick_kind(), MapB.ground(pos2.x, pos2.z), false)
			for c in get_tree().get_nodes_in_group("creatures"):
				c.state = CreatureS.WALK
				c.body.position.y = 0
	var tt := fmod(time - 3.0, 3.0)
	if tt > 2.4 and not has_meta("shot%d" % idx):
		set_meta("shot%d" % idx, true)
		get_viewport().get_texture().get_image().save_png(shot_dir + "/v%d.png" % idx)
