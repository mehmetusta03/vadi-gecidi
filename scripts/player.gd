extends CharacterBody3D
## Birinci sahis oyuncu: hareket, dayaniklilik, can yenilenmesi, 6 silah yuvasi.
## Yuva 0 (Sok tabancasi) basta acik; digerleri yoldan toplanir ve her biri bir oncekinden gucludur.

const VX = preload("res://scripts/vx.gd")

const WALK_SPEED := 6.0
const SPRINT_SPEED := 10.0
const JUMP_VEL := 5.8
const SENS := 0.0025
const GRAVITY := 15.0
const TOOL_POS := Vector3(0.19, -0.17, -0.33)

## dmg: mermi basina hasar, cd: atis araligi, pellets: sacma sayisi, spread: sapma,
## aoe: alan hasari yaricapi (0 = yok), speed: mermi hizi (0 = aninda isabet), grav: mermi duser mi
const WEAPONS := [
	{"name": "Şok tabancası", "dmg": 15.0, "cd": 0.2, "pellets": 1, "spread": 0.01, "aoe": 0.0, "speed": 0.0, "grav": false, "col": Color(1.0, 0.55, 0.15), "recoil": 0.07},
	{"name": "Pompalı", "dmg": 11.0, "cd": 0.7, "pellets": 8, "spread": 0.06, "aoe": 0.0, "speed": 0.0, "grav": false, "col": Color(1.0, 0.8, 0.4), "recoil": 0.25},
	{"name": "Otomatik tüfek", "dmg": 17.0, "cd": 0.09, "pellets": 1, "spread": 0.016, "aoe": 0.0, "speed": 0.0, "grav": false, "col": Color(0.5, 0.85, 1.0), "recoil": 0.05},
	{"name": "Bomba atar", "dmg": 75.0, "cd": 0.85, "pellets": 1, "spread": 0.0, "aoe": 4.5, "speed": 26.0, "grav": true, "col": Color(1.0, 0.7, 0.2), "recoil": 0.2},
	{"name": "Plazma topu", "dmg": 110.0, "cd": 1.0, "pellets": 1, "spread": 0.0, "aoe": 3.5, "speed": 45.0, "grav": false, "col": Color(0.75, 0.4, 1.0), "recoil": 0.18},
	{"name": "Roketatar", "dmg": 170.0, "cd": 1.3, "pellets": 1, "spread": 0.0, "aoe": 6.0, "speed": 34.0, "grav": false, "col": Color(1.0, 0.45, 0.15), "recoil": 0.3},
]
const SLOTS := 6
# atilma: kisa, hizli, hasarsiz kacis
const DASH_SPEED := 27.0
const DASH_TIME := 0.18
const DASH_SAFE := 0.3    # bu sure boyunca vurulmazsin
const DASH_GAP := 0.65
const DASH_COST := 14.0
# yetenekler: yaratik oldurdukce dolar
const ICE_KILLS := 8.0
const ICE_R := 12.0
const ICE_TIME := 2.5
const RAGE_KILLS := 25.0
const RAGE_TIME := 5.0
const RAGE_MAX := 8.0    # oldurmelerle uzasa da toplam bu kadar
const HIT_GAP := 0.35  # kalabalik surunun ayni anda vurup oldurmesini onler
## Silah alininca gelen mermi (0. yuva sinirsiz); en fazla iki kati tasinir
const AMMO := [0, 18, 100, 8, 8, 5]

var main
var health := 100.0
var stamina := 100.0
var dead := false
var head: Node3D
var cam: Camera3D
var tools_root: Node3D
var tool_models := []
var tool := 0
var unlocked := [true, false, false, false, false, false]
var cooldown := 0.0
var bob_t := 0.0
var recoil := 0.0
var sway := Vector2.ZERO
var since_hit := 10.0
var exhausted := false
var water_y := -1000.0
var on_ice := false     # donmus gol: hizlanmak da durmak da zor
var cold_t := 0.0       # Buzcu vurunca yavaslar
var force_fire := false
var ammo := [0, 0, 0, 0, 0, 0]
var step_i := 0
var air_v := 0.0
var dash_t := 0.0       # kalan atilma suresi
var dash_safe := 0.0
var dash_cd := 0.0
var dash_dir := Vector3.ZERO
var ice_n := 0.0         # dolan Buz Patlamasi (0 - ICE_KILLS)
var rage_n := 0.0        # dolan Ofke (0 - RAGE_KILLS)
var rage_t := 0.0        # kalan Ofke suresi
var ram_t := 0.0
var rage_total := 0.0    # bu Ofke toplam ne kadar surecek
var rage_kills := 0      # bu Ofke'deki seri
var shake := 0.0
var rage_fire := []      # silahtaki ve ayaktaki alevler
var rage_light: OmniLight3D
var charge_mult := 1.0
var crowd := 0.0   # 0-1: dibindeki yaratiklar kosmayi zorlastirir
var muzzle: OmniLight3D
# guclendirmeler
var max_health := 100.0
var max_stamina := 100.0
var dmg_mult := 1.0
var rate_mult := 1.0
var speed_mult := 1.0
var regen_mult := 1.0
var ammo_mult := 1.0
var aoe_mult := 1.0
var leech := 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.4
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	head = Node3D.new()
	head.position.y = 1.65
	add_child(head)
	cam = Camera3D.new()
	cam.fov = Game.values.fov
	cam.near = 0.03
	cam.far = 700.0
	head.add_child(cam)
	cam.current = true
	tools_root = Node3D.new()
	tools_root.position = TOOL_POS
	tools_root.scale = Vector3.ONE * 0.62
	cam.add_child(tools_root)
	tools_root.add_child(VX.arm_model())
	for i in SLOTS:
		var m := VX.weapon_model(i)
		m.visible = i == 0
		tools_root.add_child(m)
		tool_models.append(m)
	muzzle = OmniLight3D.new()
	muzzle.omni_range = 7.0
	muzzle.light_energy = 0.0
	muzzle.position = Vector3(0, 0.05, -0.7)
	tools_root.add_child(muzzle)
	build_rage_fx()
	for n in tools_root.find_children("*", "GeometryInstance3D", true, false):
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func unlock_all() -> void:
	for i in SLOTS:
		unlocked[i] = true
		ammo[i] = AMMO[i]


## Yeni silah acilirsa true doner
func unlock(slot: int) -> bool:
	var had: bool = unlocked[slot]
	unlocked[slot] = true
	ammo[slot] = min(ammo_cap(slot), ammo[slot] + int(AMMO[slot] * ammo_mult))
	main.hud.set_unlocked(unlocked)
	main.hud.set_ammo(self)
	if had:
		return false
	set_tool(slot)
	return true


func _unhandled_input(event: InputEvent) -> void:
	if dead:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s: float = SENS * Game.values.sensitivity
		rotate_y(-event.relative.x * s)
		head.rotate_x(event.relative.y * s * (1.0 if Game.values.invert_y else -1.0))
		head.rotation.x = clamp(head.rotation.x, -1.5, 1.5)
		sway += Vector2(event.relative.x, event.relative.y) * 0.0004
	elif event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cycle(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cycle(1)
	else:
		for i in SLOTS:
			if event.is_action_pressed("tool_%d" % (i + 1)):
				if unlocked[i]:
					set_tool(i)
				else:
					main.hud.msg("Bu silahı henüz bulmadın.", 1.2)


func ammo_cap(slot: int) -> int:
	return int(AMMO[slot] * 2 * ammo_mult)


func needs_ammo() -> bool:
	for i in range(1, SLOTS):
		if unlocked[i] and ammo[i] < ammo_cap(i):
			return true
	return false


## En bos silahtan baslayarak mermi verir; k: baslangic mermisinin orani
func gain_ammo(k: float, all := false) -> void:
	var best := -1
	for i in range(1, SLOTS):
		if not unlocked[i] or ammo[i] >= ammo_cap(i):
			continue
		if all:
			ammo[i] = min(ammo_cap(i), ammo[i] + int(ceil(AMMO[i] * k)))
		elif best < 0 or float(ammo[i]) / ammo_cap(i) < float(ammo[best]) / ammo_cap(best):
			best = i
	if best > 0:
		ammo[best] = min(ammo_cap(best), ammo[best] + int(ceil(AMMO[best] * k)))
	main.hud.set_ammo(self)


func heal(n: float) -> void:
	health = min(max_health, health + n)


func cycle(step: int) -> void:
	var i := tool
	for k in SLOTS:
		i = (i + step + SLOTS) % SLOTS
		if unlocked[i]:
			set_tool(i)
			return


func set_tool(i: int) -> void:
	tool = i
	for j in tool_models.size():
		tool_models[j].visible = j == i
	recoil = 0.12
	cooldown = min(cooldown, 0.15)
	if main and main.hud:
		main.hud.set_tool(i)


func _physics_process(delta: float) -> void:
	if dead:
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_VEL
	var iv := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := (transform.basis * Vector3(iv.x, 0, iv.y)).normalized()
	var want_sprint := Input.is_action_pressed("sprint") and iv.y < 0.1 and iv.length() > 0.1
	if stamina <= 0.0:
		exhausted = true
	if exhausted and stamina > 30.0:
		exhausted = false
	var sprint := want_sprint and not exhausted
	if sprint:
		stamina = max(0.0, stamina - 20.0 * delta)
	else:
		stamina = min(max_stamina, stamina + 18.0 * delta)
	var sp := SPRINT_SPEED if sprint else WALK_SPEED
	sp *= speed_mult
	cold_t -= delta
	if cold_t > 0.0:
		sp *= 0.6
	crowd = lerp(crowd, main.crowding(), clamp(delta * 8.0, 0.0, 1.0))
	sp *= 1.0 - 0.35 * crowd
	if rage_t > 0.0:
		sp = WALK_SPEED * speed_mult * (2.1 if sprint else 1.6)
	if global_position.y < water_y - 0.2:
		sp *= 0.5
	var accel := 12.0 if is_on_floor() else 4.0
	if on_ice and is_on_floor():
		accel = 1.5
	velocity.x = lerp(velocity.x, dir.x * sp, clamp(accel * delta, 0.0, 1.0))
	velocity.z = lerp(velocity.z, dir.z * sp, clamp(accel * delta, 0.0, 1.0))
	if not is_on_floor():
		air_v = velocity.y
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if Input.is_action_just_pressed("skill"):
			ice_blast()
		if Input.is_action_just_pressed("super"):
			rage()
	update_rage(delta)
	dash_cd -= delta
	dash_safe -= delta
	if Input.is_action_just_pressed("dash") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		dash(dir)
	if dash_t > 0.0:
		dash_t -= delta
		velocity.x = dash_dir.x * DASH_SPEED
		velocity.z = dash_dir.z * DASH_SPEED
		velocity.y = max(velocity.y, 0.0)
		if dash_t <= 0.0:
			# atilma bitince savrulma: normal kosu hizina in
			velocity.x = dash_dir.x * SPRINT_SPEED
			velocity.z = dash_dir.z * SPRINT_SPEED
	move_and_slide()
	if is_on_floor() and air_v < -4.0:
		Sfx.play("inis", clamp(-14.0 - air_v, -10.0, 0.0))
		air_v = 0.0
	if global_position.y < -40:
		main.player_fell()

	since_hit += delta
	if since_hit > 4.0 / regen_mult and health < max_health:
		heal(7.0 * regen_mult * delta)
	main.hud.set_health(health, max_health)
	main.hud.set_stamina(stamina / max_stamina, exhausted)
	main.hud.set_dash(dash_cd <= 0.0 and stamina >= DASH_COST)

	var hs := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and hs > 0.5:
		bob_t += delta * hs * 1.5
		if int(bob_t / TAU) != step_i:
			step_i = int(bob_t / TAU)
			Sfx.play("adim%d" % (randi() % 3), -9.0 if sprint else -14.0, 1.0, 0.12)
	head.position.y = lerp(head.position.y, 1.65 + sin(bob_t) * 0.045, 0.3)
	cam.fov = lerp(cam.fov, Game.values.fov + (8.0 if (sprint and hs > 7.0) else 0.0) + (14.0 if dash_t > 0.0 else 0.0) + (12.0 if rage_t > 0.0 else 0.0), 0.3 if dash_t > 0.0 else 0.08)
	shake = move_toward(shake, 0.0, delta * 1.8)
	var sk: float = shake * shake * 0.12 + (0.004 if rage_t > 0.0 else 0.0)
	cam.h_offset = randf_range(-sk, sk)
	cam.v_offset = randf_range(-sk, sk)
	recoil = lerp(recoil, 0.0, clamp(delta * 10.0, 0.0, 1.0))
	sway = sway.lerp(Vector2.ZERO, clamp(delta * 8.0, 0.0, 1.0))
	sway = sway.limit_length(0.05)
	tools_root.position = TOOL_POS + Vector3(cos(bob_t * 0.5) * 0.012 - sway.x, abs(sin(bob_t * 0.5)) * 0.01 + sway.y - recoil * 0.3, recoil)
	tools_root.rotation = Vector3(recoil * 2.0 + sway.y * 2.0, -sway.x * 2.0, 0)

	# Ates: fare tusunun o anki durumu her karede okunur, boylece tus "takili" kalmaz
	muzzle.light_energy = move_toward(muzzle.light_energy, 0.0, delta * 60.0)
	cooldown -= delta
	var held := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if (held or force_fire) and cooldown <= 0.0:
		fire()


func build_rage_fx() -> void:
	for spec in [[tools_root, Vector3(0, 0.03, -0.3), 0.14, 0.075, 26, 0.55], [self, Vector3(0, 0.05, 0), 2.1, 0.42, 40, 0.45]]:
		var m: StandardMaterial3D = VX.glow(Color(1.0, 0.45, 0.1), spec[5]).duplicate()
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = VX.soft_tex()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * spec[3]
		q.material = m
		var f := CPUParticles3D.new()
		f.mesh = q
		f.amount = spec[4]
		f.lifetime = 0.45
		f.local_coords = spec[0] == tools_root
		f.direction = Vector3.UP
		f.spread = 25.0
		f.gravity = Vector3(0, 1.2, 0)
		f.initial_velocity_min = 0.3
		f.initial_velocity_max = 0.8
		if spec[0] == tools_root:
			f.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			f.emission_box_extents = Vector3(0.04, 0.03, 0.22)
		else:
			f.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			f.emission_ring_axis = Vector3.UP
			f.emission_ring_radius = spec[2]
			f.emission_ring_inner_radius = 1.7
			f.emission_ring_height = 0.1
		var gr := Gradient.new()
		gr.set_color(0, Color(1, 0.9, 0.45, 1))
		gr.set_color(1, Color(1, 0.15, 0.02, 0))
		f.color_ramp = gr
		f.emitting = false
		f.position = spec[1]
		spec[0].add_child(f)
		rage_fire.append(f)
	rage_light = OmniLight3D.new()
	rage_light.light_color = Color(1.0, 0.5, 0.15)
	rage_light.omni_range = 11.0
	rage_light.light_energy = 0.0
	rage_light.position.y = 1.6
	add_child(rage_light)


## Oldurulen her yaratik iki yetenegi de doldurur. Ofke surerken Ofke dolmaz
func charge(n: float) -> void:
	n *= charge_mult
	if rage_t > 0.0:
		# seri: her oldurme Ofke'yi uzatir
		rage_kills += 1
		var more: float = clamp(RAGE_MAX - rage_total, 0.0, 0.25)
		rage_total += more
		rage_t += more
		main.hud.rage_combo(rage_kills)
	if ice_n < ICE_KILLS:
		ice_n = min(ICE_KILLS, ice_n + n)
		if ice_n >= ICE_KILLS:
			Sfx.play("hazir", -6.0)
			main.hud.msg("Buz Patlaması hazır: F", 2.0)
	if rage_t <= 0.0 and rage_n < RAGE_KILLS:
		rage_n = min(RAGE_KILLS, rage_n + n)
		if rage_n >= RAGE_KILLS:
			Sfx.play("hazir", -2.0, 0.75)
			main.hud.msg("ÖFKE HAZIR: G", 2.5)


## F: cevredeki butun yaratiklari dondurur
func ice_blast() -> bool:
	if dead or main.finished or ice_n < ICE_KILLS:
		return false
	ice_n = 0.0
	main.ice_blast(global_position, ICE_R, ICE_TIME)
	return true


## G: kisa sureligine yenilmez ol
func rage() -> bool:
	if dead or main.finished or rage_n < RAGE_KILLS:
		return false
	rage_n = 0.0
	cold_t = 0.0
	rage_t = RAGE_TIME
	rage_total = RAGE_TIME
	ram_t = 0.0
	stamina = max_stamina
	exhausted = false
	rage_kills = 0
	shake = 1.0
	for f in rage_fire:
		f.emitting = true
	main.rage_start(global_position)
	return true


func update_rage(delta: float) -> void:
	main.hud.set_skills(ice_n / ICE_KILLS, rage_n / RAGE_KILLS, min(rage_t / RAGE_TIME, 1.0))
	rage_light.light_energy = move_toward(rage_light.light_energy, 1.5 + randf() * 0.6 if rage_t > 0.0 else 0.0, delta * 20.0)
	if rage_t <= 0.0:
		return
	rage_t -= delta
	if rage_t <= 0.0:
		end_rage()
		return
	stamina = max_stamina
	ram_t -= delta
	if ram_t <= 0.0:
		ram_t = 0.15
		main.ram(global_position, 2.6)


func end_rage() -> void:
	rage_t = 0.0
	for f in rage_fire:
		f.emitting = false
	main.rage_end(rage_kills)


## Gidilen yone, duruyorsan ileri atilir. Yaratik kalabaligi yavaslatamaz
func dash(dir: Vector3) -> bool:
	if dead or dash_cd > 0.0 or stamina < DASH_COST:
		return false
	dash_dir = dir if dir != Vector3.ZERO else -transform.basis.z
	dash_t = DASH_TIME
	dash_safe = DASH_SAFE
	dash_cd = DASH_GAP
	stamina -= DASH_COST
	Sfx.play("atil", -4.0)
	return true


func forward() -> Vector3:
	return -cam.global_transform.basis.z


func tip() -> Vector3:
	return tools_root.global_position + forward() * 0.3


func fire() -> void:
	if tool > 0 and ammo[tool] <= 0:
		# mermi bitti: elde kalan en guclu silaha gec
		Sfx.play("bos")
		main.hud.msg("%s: mermi bitti!" % WEAPONS[tool].name, 1.5)
		for i in range(SLOTS - 1, -1, -1):
			if unlocked[i] and (i == 0 or ammo[i] > 0):
				set_tool(i)
				break
		cooldown = 0.35
		return
	var w: Dictionary = WEAPONS[tool]
	if tool > 0 and rage_t <= 0.0:
		ammo[tool] -= 1
		main.hud.set_ammo(self)
	cooldown = w.cd / rate_mult / (1.3 if rage_t > 0.0 else 1.0)
	var dm := dmg_mult * (2.0 if rage_t > 0.0 else 1.0)
	recoil = w.recoil
	muzzle.light_color = w.col
	muzzle.light_energy = 4.0
	var raging := rage_t > 0.0
	if raging:
		shake = max(shake, 0.42)
		muzzle.light_energy = 6.0
	Sfx.play("silah%d" % tool, [-9.0, -4.0, -10.0, -5.0, -6.0, -4.0][tool] + (4.0 if raging else 0.0), 0.72 if raging else 1.0)
	var from := cam.global_position
	if w.speed > 0.0:
		var aim := from + forward() * 60.0
		var q := PhysicsRayQueryParameters3D.create(from, aim, 1 | 4)
		q.exclude = [get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit:
			aim = hit.position
		var v: Vector3 = (aim - tip()).normalized() * w.speed
		if w.grav:
			v += Vector3.UP * 3.0
		main.projectile(tip(), v, w.grav, w.dmg * dm, w.aoe * aoe_mult * (1.4 if raging else 1.0), Color(1.0, 0.45, 0.1) if raging else w.col)
		return
	var space := get_world_3d().direct_space_state
	for k in w.pellets:
		var s: float = w.spread
		var dir := (forward() + Vector3(randf_range(-s, s), randf_range(-s, s), randf_range(-s, s))).normalized()
		var q2 := PhysicsRayQueryParameters3D.create(from, from + dir * 70.0, 1 | 4)
		q2.exclude = [get_rid()]
		var hit2 := space.intersect_ray(q2)
		var end: Vector3 = hit2.position if hit2 else from + dir * 70.0
		main.beam(tip(), end, Color(1.0, 0.4, 0.08) if raging else w.col, 0.09 if raging else 0.05)
		if raging and k == 0:
			main.rage_hit(end, hit2.collider if hit2 else null, w.dmg * w.pellets * dm * 0.35)
		main.burst(end, [w.col], 3 if w.pellets > 1 else 5, true)
		if hit2 and hit2.collider and hit2.collider.has_method("hit_blaster"):
			hit2.collider.hit_blaster(w.dmg * dm)


## pierce: firtina ve dusme gibi, kisa dokunulmazligi yok sayan hasar
func damage(n: float, pierce := false) -> void:
	if dead or main.finished or (not pierce and (since_hit < HIT_GAP or dash_safe > 0.0 or rage_t > 0.0)):
		return
	health = max(0.0, health - n * Game.dmg_scale())
	since_hit = 0.0
	Sfx.play("yaralan", -3.0)
	main.hud.set_health(health, max_health)
	main.hud.flash()
	head.rotation.z = randf_range(-0.05, 0.05)
	create_tween().tween_property(head, "rotation:z", 0.0, 0.25)
	if health <= 0:
		dead = true
		main.player_died()


func respawn(pos: Vector3) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	rotation.y = 0.0
	head.rotation = Vector3.ZERO
	health = max_health
	stamina = max_stamina
	since_hit = 10.0
	air_v = 0.0
	dash_t = 0.0
	dash_cd = 0.0
	if rage_t > 0.0:
		end_rage()
	cooldown = 0.0
	dead = false
