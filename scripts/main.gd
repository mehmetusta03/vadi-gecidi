extends Node3D
## Ana sahne: ortam, harita, oyuncu, HUD, yolculuk hedefi (kontrol noktalari, tahliye),
## rastgele yaratik dogurma, mermiler ve efektler.

const VX = preload("res://scripts/vx.gd")
const MapB = preload("res://scripts/map.gd")
const PlayerS = preload("res://scripts/player.gd")
const CreatureS = preload("res://scripts/creature.gd")
const HudS = preload("res://scripts/hud.gd")

const WEIGHTS := {"zip": 3, "bot": 2, "viz": 2, "kaya": 1, "kiv": 2, "orm": 3}

var player
var hud
var info: Dictionary
var checkpoints := []
var respawn_pos := Vector3.ZERO
var started := false
var finished := false
var respawning := false
var ai_paused := false
var run_time := 0.0
var deaths := 0
var time := 0.0
var spawn_t := 2.0
var pending_splits := 0
var kills := 0
var bolts := []
var particle_lit: BoxMesh
var particle_glow: BoxMesh
var beacon: Node3D
var hp_mult := 1.0
var pickups := []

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
	var pm := StandardMaterial3D.new()
	pm.vertex_color_use_as_albedo = true
	pm.roughness = 0.8
	particle_lit = BoxMesh.new()
	particle_lit.size = Vector3(0.1, 0.1, 0.1)
	particle_lit.material = pm
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.vertex_color_use_as_albedo = true
	particle_glow = BoxMesh.new()
	particle_glow.size = Vector3(0.08, 0.08, 0.08)
	particle_glow.material = gm

	info = MapB.build(self)
	beacon = info.beacon
	for cp in info.checkpoints:
		checkpoints.append(build_checkpoint(cp))
	respawn_pos = info.start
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
	hud.msg("HEDEF: Kuzeydeki tahliye noktasına ulaş. Yola çıkınca yaratıklar gelecek!", 8.0)
	if autotest:
		started = true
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
		player.health = 100.0
		hud.msg("%s zaten sende. Can yenilendi." % HudS.NAMES[d.slot], 2.5)
	burst(d.node.global_position + Vector3.UP * 1.4, [Color(0.4, 0.9, 1.0), Color.WHITE], 24, true)
	d.node.queue_free()


func damage_number(pos: Vector3, n: float, cause: String) -> void:
	var l := Label3D.new()
	l.text = str(int(round(n)))
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = 40
	l.outline_size = 10
	l.pixel_size = 0.006
	var col := Color(1, 0.95, 0.6)
	match cause:
		"ice":
			col = Color(0.6, 0.9, 1.0)
		"zap":
			col = Color(1.0, 1.0, 0.4)
		"knock", "wind":
			col = Color(0.85, 1.0, 0.85)
		"crush":
			col = Color(1.0, 0.5, 0.5)
	l.modulate = col
	add_child(l)
	l.global_position = pos + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y + 1.0, 0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.2)
	tw.chain().tween_callback(l.queue_free)


func _on_supply(b, d: Dictionary) -> void:
	if b != player or d.supply_t > 0:
		return
	d.supply_t = 25.0
	player.health = 100.0
	hud.msg("İkmal alındı: can yenilendi.", 2.5)
	burst(d.pos + Vector3.UP, [Color(0.4, 1, 0.5), Color.WHITE], 16, true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		get_tree().reload_current_scene()


# ---------- Ilerleme ----------
func progress() -> float:
	return clamp((MapB.Z_START - player.global_position.z) / (MapB.Z_START - MapB.Z_END), 0.0, 1.0)


func remaining_m() -> int:
	return int(max(0.0, player.global_position.z - MapB.Z_END) * 1.08)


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
		started = true
		hud.msg("Yola çıktın! Durma, koşmaya devam et.", 3.0)
	if started and not finished:
		run_time += delta
		for cp in checkpoints:
			if not cp.reached and pz < cp.z:
				cp.reached = true
				respawn_pos = cp.pos
				cp.ring.visible = false
				hud.msg("Kontrol noktası: %s. Öldüğünde buradan devam edeceksin." % cp.name, 3.0)
				burst(cp.pos + Vector3.UP, [Color(1, 0.6, 0.15), Color.WHITE], 20, true)
		if not respawning and shot_dir == "":
			spawn_tick(delta)
		var f: Vector3 = info.finish
		if Vector2(player.global_position.x - f.x, pz - f.z).length() < 7.0:
			win()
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
	var max_alive := int(lerp(4.0, 9.0, p))
	if spawn_t <= 0 and alive_count() < max_alive:
		hp_mult = 1.0 + p * 0.3
		spawn_random()
		if randf() < 0.1 + p * 0.3:
			spawn_random()
		spawn_t = lerp(2.8, 1.2, p) * randf_range(0.7, 1.3)
	# geride kalan yaratiklari kaldir
	for c in get_tree().get_nodes_in_group("creatures"):
		if c.global_position.z - player.global_position.z > 40.0:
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


func spawn_creature(kind: String, pos: Vector3, small := false) -> void:
	var c = CreatureS.new()
	c.kind = kind
	c.small = small
	c.skip_rise = small
	c.main = self
	c.player = player
	c.position = pos
	if small:
		pending_splits = max(0, pending_splits - 1)
	add_child(c)


func despawn(c) -> void:
	c.dead = true
	c.remove_from_group("creatures")
	c.queue_free()


func on_creature_died(_c, _cause: String) -> void:
	kills += 1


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
	hud.banner("YENİLDİN!", "Son kontrol noktasından devam ediliyor...", Color("ff4d4d"))
	await get_tree().create_timer(2.5).timeout
	clear_creatures()
	player.respawn(respawn_pos)
	hud.banner("", "")
	spawn_t = 4.0
	respawning = false


func player_fell() -> void:
	player.damage(999)


func win() -> void:
	finished = true
	clear_creatures()
	var mins := int(run_time) / 60
	var secs := int(run_time) % 60
	hud.banner("TAHLİYE BAŞARILI!", "Süre %d:%02d · Ölüm: %d · Durdurulan yaratık: %d · R: yeniden oyna" % [mins, secs, deaths, kills])
	if autotest:
		print("AUTOTEST: tahliye basarili, sure=%.1f olum=%d kills=%d" % [run_time, deaths, kills])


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
	trail.mesh = particle_glow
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
	var ring := VX.add(self, VX.torus_m(0.3, 0.5), VX.glow(Color(1.0, 0.6, 0.2), 1.5, 0.8), pos + Vector3.UP * 0.15, Vector3.ZERO, Vector3(1, 0.3, 1))
	var tw := create_tween()
	tw.tween_property(ring, "scale", Vector3(radius * 2.2, 0.3, radius * 2.2), 0.3)
	tw.tween_callback(ring.queue_free)
	burst(pos + Vector3.UP * 0.2, [Color(0.4, 0.33, 0.25), Color(0.3, 0.25, 0.2)], 26)
	if player.global_position.distance_to(pos) < radius and not player.dead:
		player.damage(dmg)
		player.velocity += (player.global_position - pos).normalized() * 8.0 + Vector3.UP * 4.0


# ---------- Efektler ----------
func beam(a: Vector3, b: Vector3, col: Color, life := 0.1) -> void:
	var len := a.distance_to(b)
	if len < 0.05:
		return
	var n := Node3D.new()
	add_child(n)
	n.global_position = (a + b) / 2.0
	n.look_at(b, Vector3.UP if absf((b - a).normalized().y) < 0.99 else Vector3.RIGHT)
	VX.add(n, VX.cyl_m(0.025, 0.025, len, 6), VX.glow(col, 3.0), Vector3.ZERO, Vector3(PI / 2, 0, 0))
	VX.add(n, VX.cyl_m(0.07, 0.07, len, 6), VX.glow(col, 0.8, 0.4), Vector3.ZERO, Vector3(PI / 2, 0, 0))
	get_tree().create_timer(life).timeout.connect(n.queue_free)


func burst(pos: Vector3, cols: Array, n: int, glow := false) -> void:
	var per: int = max(1, n / cols.size())
	for c in cols:
		var p := CPUParticles3D.new()
		p.one_shot = true
		p.explosiveness = 1.0
		p.amount = per
		p.lifetime = 0.9
		p.mesh = particle_glow if glow else particle_lit
		p.direction = Vector3.UP
		p.spread = 180.0
		p.initial_velocity_min = 2.0
		p.initial_velocity_max = 6.0
		p.gravity = Vector3(0, -14, 0)
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.4
		p.color = c
		add_child(p)
		p.global_position = pos
		p.emitting = true
		get_tree().create_timer(1.5).timeout.connect(p.queue_free)


func dust(pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.2, 1.2)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = m
	p.mesh = q
	p.one_shot = true
	p.explosiveness = 0.8
	p.amount = 14
	p.lifetime = 1.4
	p.direction = Vector3.UP
	p.spread = 60.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 2.0
	p.gravity = Vector3(0, 0.3, 0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.6
	var gr := Gradient.new()
	gr.set_color(0, Color(0.5, 0.42, 0.32, 0.7))
	gr.set_color(1, Color(0.5, 0.42, 0.32, 0.0))
	p.color_ramp = gr
	add_child(p)
	p.global_position = pos + Vector3.UP * 0.3
	p.emitting = true
	get_tree().create_timer(2.0).timeout.connect(p.queue_free)


# ---------- Otomatik test ve ekran goruntusu ----------
func run_autotest(delta: float) -> void:
	at_t -= delta
	if at_t > 0:
		return
	at_t = 0.4
	at_n += 1
	player.health = 100.0
	if at_n % 10 == 0 and not finished:
		# oyuncuyu yol boyunca ilerlet
		var z: float = player.global_position.z - 12.0
		if absf(z - MapB.RAVINE_Z) < 9.0:
			z = MapB.RAVINE_Z - 10.0
		player.global_position = MapB.ground(MapB.px(z), z) + Vector3.UP * 1.0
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
		print("AUTOTEST t=%.1f z=%.0f alive=%d kills=%d deaths=%d shots=%d bolts=%d" % [time, player.global_position.z, alive_count(), kills, deaths, shots.size(), bolts.size()])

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
