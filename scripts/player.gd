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
var force_fire := false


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
	cam.fov = 75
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
	for n in tools_root.find_children("*", "GeometryInstance3D", true, false):
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func unlock_all() -> void:
	for i in SLOTS:
		unlocked[i] = true


## Yeni silah acilirsa true doner
func unlock(slot: int) -> bool:
	if unlocked[slot]:
		return false
	unlocked[slot] = true
	main.hud.set_unlocked(unlocked)
	set_tool(slot)
	return true


func _unhandled_input(event: InputEvent) -> void:
	if dead:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * SENS)
		head.rotate_x(-event.relative.y * SENS)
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
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		for i in SLOTS:
			if event.is_action_pressed("tool_%d" % (i + 1)):
				if unlocked[i]:
					set_tool(i)
				else:
					main.hud.msg("Bu silahı henüz bulmadın.", 1.2)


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
		stamina = min(100.0, stamina + 18.0 * delta)
	var sp := SPRINT_SPEED if sprint else WALK_SPEED
	if global_position.y < water_y - 0.2:
		sp *= 0.5
	var accel := 12.0 if is_on_floor() else 4.0
	velocity.x = lerp(velocity.x, dir.x * sp, clamp(accel * delta, 0.0, 1.0))
	velocity.z = lerp(velocity.z, dir.z * sp, clamp(accel * delta, 0.0, 1.0))
	move_and_slide()
	if global_position.y < -40:
		main.player_fell()

	since_hit += delta
	if since_hit > 4.0 and health < 100.0:
		health = min(100.0, health + 7.0 * delta)
	main.hud.set_health(health)
	main.hud.set_stamina(stamina, exhausted)

	var hs := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and hs > 0.5:
		bob_t += delta * hs * 1.5
	head.position.y = lerp(head.position.y, 1.65 + sin(bob_t) * 0.045, 0.3)
	cam.fov = lerp(cam.fov, 83.0 if (sprint and hs > 7.0) else 75.0, 0.08)
	recoil = lerp(recoil, 0.0, clamp(delta * 10.0, 0.0, 1.0))
	sway = sway.lerp(Vector2.ZERO, clamp(delta * 8.0, 0.0, 1.0))
	sway = sway.limit_length(0.05)
	tools_root.position = TOOL_POS + Vector3(cos(bob_t * 0.5) * 0.012 - sway.x, abs(sin(bob_t * 0.5)) * 0.01 + sway.y - recoil * 0.3, recoil)
	tools_root.rotation = Vector3(recoil * 2.0 + sway.y * 2.0, -sway.x * 2.0, 0)

	# Ates: fare tusunun o anki durumu her karede okunur, boylece tus "takili" kalmaz
	cooldown -= delta
	var held := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if (held or force_fire) and cooldown <= 0.0:
		fire()


func forward() -> Vector3:
	return -cam.global_transform.basis.z


func tip() -> Vector3:
	return tools_root.global_position + forward() * 0.3


func fire() -> void:
	var w: Dictionary = WEAPONS[tool]
	cooldown = w.cd
	recoil = w.recoil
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
		main.projectile(tip(), v, w.grav, w.dmg, w.aoe, w.col)
		return
	var space := get_world_3d().direct_space_state
	for k in w.pellets:
		var s: float = w.spread
		var dir := (forward() + Vector3(randf_range(-s, s), randf_range(-s, s), randf_range(-s, s))).normalized()
		var q2 := PhysicsRayQueryParameters3D.create(from, from + dir * 70.0, 1 | 4)
		q2.exclude = [get_rid()]
		var hit2 := space.intersect_ray(q2)
		var end: Vector3 = hit2.position if hit2 else from + dir * 70.0
		main.beam(tip(), end, w.col, 0.05)
		main.burst(end, [w.col], 3 if w.pellets > 1 else 5, true)
		if hit2 and hit2.collider and hit2.collider.has_method("hit_blaster"):
			hit2.collider.hit_blaster(w.dmg)


func damage(n: float) -> void:
	if dead or main.finished:
		return
	health = max(0.0, health - n)
	since_hit = 0.0
	main.hud.set_health(health)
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
	health = 100.0
	stamina = 100.0
	since_hit = 10.0
	cooldown = 0.0
	dead = false
