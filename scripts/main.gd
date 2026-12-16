extends Node3D
## Ana sahne: ortam, harita, oyuncu, HUD, yolculuk hedefi (kontrol noktalari, tahliye),
## rastgele yaratik dogurma, mermiler ve efektler.

const VX = preload("res://scripts/vx.gd")
const MapB = preload("res://scripts/map.gd")
const PlayerS = preload("res://scripts/player.gd")
const CreatureS = preload("res://scripts/creature.gd")
const HudS = preload("res://scripts/hud.gd")
const FxS = preload("res://scripts/fx.gd")
const StormS = preload("res://scripts/storm.gd")
const DropS = preload("res://scripts/drops.gd")
const FinaleS = preload("res://scripts/finale.gd")
const UpgradeUI = preload("res://scripts/upgrade_ui.gd")
const EndUI = preload("res://scripts/end_ui.gd")
const MenuUI = preload("res://scripts/menu_ui.gd")

const WEIGHTS := {"zip": 3, "bot": 2, "viz": 2, "kaya": 1, "kiv": 2, "orm": 3}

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
var time := 0.0
var spawn_t := 2.0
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
	player.water_y = MapB.ph(MapB.RIVER_Z) - 1.4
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
	hud.msg("Fırtına yaklaşıyor! Yola çıkınca peşine düşecek. Kuzeydeki helikoptere ulaş.", 8.0)
	pause_layer = CanvasLayer.new()
	pause_layer.layer = 10
	add_child(pause_layer)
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
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32, -35, 0)
	sun.light_color = Color(1.0, 0.92, 0.8)
	sun.light_energy = 1.35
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
	fx.number(pos, n, Color(0.85, 1.0, 0.85) if cause == "knock" else Color(1, 0.95, 0.6), id)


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
	elif event.is_action_pressed("ui_cancel"):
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


# ---------- Ilerleme ----------
func progress() -> float:
	return clamp((MapB.Z_START - player.global_position.z) / (MapB.Z_START - MapB.Z_END), 0.0, 1.0)


func remaining_m() -> int:
	return int(max(0.0, player.global_position.z - MapB.Z_END) * 1.08)


func begin() -> void:
	started = true
	storm.active = true
	storm.place(player.global_position.z + storm.START_GAP)
	hud.msg("Fırtına peşinde! Sakın durma.", 3.0)
	run_difficulty = Game.values.difficulty
	if recording():
		Game.run_started()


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
	if absf(pz - MapB.RIVER_Z) < 12.0:
		player.water_y = MapB.river_y()
	elif absf(pz - MapB.CREEK_Z) < 5.0:
		player.water_y = MapB.creek_y()
	else:
		player.water_y = -1000.0
	if absf(pz - MapB.RAVINE_Z) < 9.0 and player.global_position.y < MapB.ph(pz) - 7.0 and not player.dead:
		hud.msg("Yarığa düştün!", 2.0)
		player_fell()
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
		if choices > 0 and not player.dead and not respawning:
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


# ---------- Yaratik dogurma ----------
func pick_kind() -> String:
	var total := 0
	for k in WEIGHTS:
		total += WEIGHTS[k]
	var r := randi() % total
	for k in WEIGHTS:
		r -= WEIGHTS[k]
		if r < 0:
			return k
	return "zip"


func spawn_tick(delta: float) -> void:
	spawn_t -= delta
	var p := progress()
	var max_alive := int(lerp(4.0, 7.0, p))
	if spawn_t <= 0 and alive_count() < max_alive:
		hp_mult = (1.0 + p * 0.3) * Game.hp_scale()
		spawn_random()
		if randf() < 0.1 + p * 0.2:
			spawn_random()
		spawn_t = lerp(3.0, 1.6, p) * randf_range(0.7, 1.3)
	# geride kalan yaratiklari kaldir
	for c in get_tree().get_nodes_in_group("creatures"):
		if not c.boss and c.global_position.z - player.global_position.z > 40.0:
			despawn(c)


## Yaratiklari oyuncunun gidis yonune gore, yeterince uzakta ve bos bir yerde dogurur.
## Kosarken hiz kadar ileriye kaydirilir; arkaya dogurulmaz.
func spawn_random() -> void:
	var pp: Vector3 = player.global_position
	var lead: float = clamp(-player.velocity.z, 0.0, 10.0) * 1.8
	var space := get_world_3d().direct_space_state
	var probe := PhysicsShapeQueryParameters3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.9
	probe.shape = sph
	probe.collision_mask = 1
	for attempt in 20:
		var z: float
		var side := randf() < 0.25
		if side:
			z = pp.z - randf_range(4.0, 16.0) - lead * 0.5
		else:
			z = pp.z - randf_range(24.0, 46.0) - lead
		z = clamp(z, MapB.Z_END + 5.0, MapB.Z_START)
		if MapB.near_water(z, 1.5):
			continue
		var w := MapB.width(z) * 0.5
		var cx := MapB.px(z)
		if MapB.has_branch(z) and absf(pp.x - MapB.pxb(pp.z)) < absf(pp.x - MapB.px(pp.z)):
			cx = MapB.pxb(z)
		var x: float
		if side:
			x = pp.x + (1.0 if randf() < 0.5 else -1.0) * randf_range(16.0, 24.0)
		else:
			x = cx + randf_range(-min(w, 16.0), min(w, 16.0))
		var pos := MapB.ground(x, z)
		if pos.distance_to(pp) < 20.0 or absf(pos.y - pp.y) > 8.0:
			continue
		if MapB.normal_at(x, z).y < 0.8:
			continue
		probe.transform = Transform3D(Basis(), pos + Vector3.UP * 1.2)
		if not space.intersect_shape(probe, 1).is_empty():
			continue
		var k := pick_kind()
		spawn_creature(k, pos + Vector3.UP * 0.1, false)
		burst(pos + Vector3.UP * 0.2, [Color(0.35, 0.27, 0.18), Color(0.25, 0.2, 0.14)], 24)
		dust(pos)
		hud.msg("%s %s!" % [CreatureS.DATA[k].name, direction_word(pos)], 1.8)
		return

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
		hp_mult = 1.2 * Game.hp_scale()
		spawn_creature(pick_kind(), pos + Vector3.UP * 0.1)
		dust(pos)
		return


func spawn_boss() -> Node3D:
	var f: Vector3 = info.finish
	var pos := MapB.ground(f.x, f.z - 13.0)
	hp_mult = 1.2 * Game.hp_scale()
	spawn_creature("kaya", pos + Vector3.UP * 0.2, false, true)
	for i in 3:
		dust(pos + Vector3(randf_range(-2, 2), 0.5, randf_range(-2, 2)))
	Sfx.at("kral", pos, 6.0)
	hud.banner("KAYA KRAL", "Yenersen helikopter hemen iner", Color("ff8a3c"))
	hud.banner_fade(3.0)
	return last_spawned


var last_spawned


func spawn_creature(kind: String, pos: Vector3, small := false, boss := false) -> void:
	var c = CreatureS.new()
	c.kind = kind
	c.small = small
	c.boss = boss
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
	if not player.dead:
		player.heal(player.leech)
	if c.boss:
		Sfx.at("patlama", c.global_position, 6.0, 0.7)
		finale.on_boss_dead()
		for i in 4:
			drops.spawn(c.global_position + Vector3(randf_range(-2, 2), 0.7, randf_range(-2, 2)), "ammo")
		return
	var r := randf() * (2.0 if c.small else 1.0)
	var pos: Vector3 = c.global_position + Vector3.UP * (0.0 if c.fly else 0.6)
	if r < 0.1:
		drops.spawn(pos, "heart")
	elif r < 0.4 and player.needs_ammo():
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
	hud.banner("", "")
	spawn_t = 4.0
	respawning = false


func player_fell() -> void:
	player.damage(9999, true)


func win() -> void:
	if finished:
		return
	finished = true
	clear_creatures()
	Sfx.play("kazan")
	if autotest:
		print("AUTOTEST: tahliye basarili, sure=%.1f olum=%d kills=%d" % [run_time, deaths, kills])


	else:
		await get_tree().create_timer(1.6, false).timeout
		end_run(true)


func end_run(won: bool) -> void:
	finished = true
	clear_creatures()
	Sfx.quiet()
	Sfx.loop("muzik", -14.0)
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
	open_overlay(ui)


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
func bolt(from: Vector3, dir: Vector3, dmg: int) -> void:
	Sfx.at("lazer", from)
	var n := Node3D.new()
	add_child(n)
	n.global_position = from
	n.look_at(from + dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT)
	VX.add(n, VX.capsule_m(0.05, 0.6), VX.pbr(Color(1.0, 0.15, 0.08), 0.3, 0.0, 8.0), Vector3.ZERO, Vector3(PI / 2, 0, 0))
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.2, 0.1)
	l.light_energy = 1.5
	l.omni_range = 3.0
	n.add_child(l)
	n.set_meta("dir", dir)
	n.set_meta("dmg", dmg)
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
			player.damage(n.get_meta("dmg"))
			burst(closest, [Color(1, 0.3, 0.1)], 6, true)
			n.queue_free()
			bolts.remove_at(i)
		elif hit or life <= 0:
			if hit:
				burst(hit.position, [Color(1, 0.4, 0.1), Color(1, 0.8, 0.4)], 8, true)
			n.queue_free()
			bolts.remove_at(i)
		else:
			n.global_position = b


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
		player.global_position = info.finish + Vector3.UP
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
