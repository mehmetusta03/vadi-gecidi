extends CharacterBody3D
## Yaratik: yerden cikar, engellerden kacarak oyuncuya kosar, hizli saldirir
## (atilma, lazer, yere vurma) ve aletlere farkli tepki verir.

const VX = preload("res://scripts/vx.gd")
const MapB = preload("res://scripts/map.gd")
enum {RISE, WALK, WINDUP, LUNGE, FROZEN, KNOCK, ZAP}

static var DATA := {
	"zip": {"name": "Zıpzıp", "hp": 40.0, "speed": 5.5, "dmg": 8, "r": 0.5, "h": 1.0, "fly": false, "range": 4.5, "windup": 0.25, "lspeed": 11.0, "ltime": 0.35, "cd": 0.8, "jump": 4.0,
		"c": [Color("ff6fb5"), Color("ffd0e6")]},
	"bot": {"name": "Çatırtı", "hp": 80.0, "speed": 3.8, "dmg": 9, "r": 0.55, "h": 1.8, "fly": false, "range": 15.0, "windup": 0.45, "cd": 1.3, "ranged": true,
		"c": [Color("8a8f98"), Color("ff3b2f")]},
	"viz": {"name": "Vızvız", "hp": 25.0, "speed": 7.0, "dmg": 6, "r": 0.4, "h": 0.8, "fly": true, "range": 5.0, "windup": 0.2, "lspeed": 14.0, "ltime": 0.35, "cd": 0.7, "jump": 0.0,
		"c": [Color("ffc61a"), Color("2a1d12")]},
	"kaya": {"name": "Kayakafa", "hp": 150.0, "speed": 3.4, "dmg": 20, "r": 0.8, "h": 2.2, "fly": false, "range": 3.0, "windup": 0.55, "cd": 1.6, "slam": true,
		"c": [Color("5e5852"), Color("ff7a1a")]},
	"kiv": {"name": "Kıvılcım", "hp": 45.0, "speed": 7.5, "dmg": 9, "r": 0.45, "h": 1.6, "fly": false, "range": 4.0, "windup": 0.15, "lspeed": 13.0, "ltime": 0.3, "cd": 0.6, "jump": 2.0,
		"c": [Color("ff7a1a"), Color("ffe14d")]},
	"orm": {"name": "Tıkırtı", "hp": 30.0, "speed": 7.0, "dmg": 5, "r": 0.6, "h": 1.0, "fly": false, "range": 4.0, "windup": 0.15, "lspeed": 12.0, "ltime": 0.3, "cd": 0.6, "jump": 3.0,
		"c": [Color("2a1f33"), Color("ff2d2d")]},
	"bocek": {"name": "Doktur Böceği", "hp": 35.0, "speed": 8.0, "dmg": 7, "r": 0.45, "h": 1.6, "fly": false, "range": 3.6, "windup": 0.3, "lspeed": 11.0, "ltime": 0.3, "cd": 1.0, "jump": 2.5,
		"c": [Color("8a4a1e"), Color("ffffff")]},
	"penguen": {"name": "Penguen", "hp": 40.0, "speed": 5.6, "dmg": 9, "r": 0.42, "h": 1.3, "fly": false, "range": 8.5, "windup": 0.4, "lspeed": 17.0, "ltime": 0.6, "cd": 1.3, "jump": 1.0,
		"c": [Color("1d2430"), Color("ffffff")]},
	"kartop": {"name": "Kartopu", "hp": 65.0, "speed": 8.6, "dmg": 11, "r": 0.7, "h": 1.4, "fly": false, "range": 3.4, "windup": 0.12, "lspeed": 12.0, "ltime": 0.35, "cd": 1.0, "jump": 2.0,
		"c": [Color("eaf3ff"), Color("9fc4ea")]},
	"buzcu": {"name": "Buzcu", "hp": 60.0, "speed": 3.6, "dmg": 7, "r": 0.5, "h": 1.7, "fly": false, "range": 17.0, "windup": 0.5, "cd": 1.7, "ranged": true, "icy": true,
		"c": [Color("6fd0ff"), Color("ffffff")]},
	"yeti": {"name": "Yeti", "hp": 160.0, "speed": 3.9, "dmg": 19, "r": 0.8, "h": 2.2, "fly": false, "range": 3.2, "windup": 0.5, "cd": 1.5, "slam": true,
		"c": [Color("e8f1ff"), Color("5aa8ff")]},
	"kopek": {"name": "Robot Köpek", "hp": 45.0, "speed": 8.2, "dmg": 8, "r": 0.45, "h": 1.0, "fly": false, "range": 5.0, "windup": 0.28, "lspeed": 13.5, "ltime": 0.4, "cd": 0.9, "jump": 3.0,
		"c": [Color("39414d"), Color("ff3b2f")]},
	"drone": {"name": "Drone", "hp": 30.0, "speed": 6.0, "dmg": 6, "r": 0.45, "h": 0.7, "fly": true, "range": 14.0, "windup": 0.45, "cd": 1.6, "ranged": true, "icy": false,
		"c": [Color("2b313b"), Color("ff3b2f")]},
	"patlak": {"name": "Bombacı", "hp": 40.0, "speed": 6.6, "dmg": 18, "r": 0.5, "h": 1.2, "fly": false, "range": 2.9, "windup": 0.6, "cd": 1.0, "boom": true,
		"c": [Color("ffb21a"), Color("2a2a2a")]},
	"dev": {"name": "Demir Dev", "hp": 165.0, "speed": 3.8, "dmg": 19, "r": 0.8, "h": 2.2, "fly": false, "range": 3.2, "windup": 0.5, "cd": 1.5, "slam": true,
		"c": [Color("6b7482"), Color("ffb21a")]},
}

var kind := "zip"
var small := false
var boss := false   # Kaya Kral: dev Kayakafa
var skip_rise := false
var main
var player
var state := RISE
var t := 0.0
var body: Node3D
var d: Dictionary
var fly := false
var speed := 3.0
var bs := 1.0
var ph := 0.0
var slow_t := 0.0
var attack_cd := 0.6
var steer_t := 0.0
var steer_dir := Vector3.FORWARD
var hit_done := false
var freeze_time := 1.0
var freeze_lethal := true
var knock_time := 1.0
var kill_on_end := true
var ice: MeshInstance3D
var dead := false
var elite := ""      # "kalkan": once altin kalkani kirilir | "coban": yanindakileri iyilestirir
var shield := 0.0
var shield_max := 0.0
var bubble: MeshInstance3D
var orb: MeshInstance3D
var heal_t := 1.5
var phase2 := false  # Kaya Kral: can yariya inince
var throw_t := 5.0
var mouth: AudioStreamPlayer3D   # Doktur Bocegi'nin sesi
var talk_t := 0.0
var p := {}
var hp := 50.0
var max_hp := 50.0
var bar: Node3D
var bar_fill: MeshInstance3D
var bar_t := 0.0
var chill := 0.0
var chill_t := 0.0
var impact := false
var fall_dmg := 0.0


func _ready() -> void:
	d = DATA[kind]
	fly = d.fly
	bs = 0.6 if small else (1.9 if boss else (1.22 if elite != "" else 1.0))
	speed = d.speed * (1.15 if small else 1.0) * randf_range(0.9, 1.1)
	ph = randf() * 6.0
	collision_layer = 4
	collision_mask = 1
	floor_max_angle = deg_to_rad(55.0)
	floor_snap_length = 0.5
	add_to_group("creatures")
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = d.r * bs
	cap.height = max(d.h * bs, cap.radius * 2.0)
	cs.shape = cap
	cs.position.y = 0.0 if fly else cap.height / 2.0
	add_child(cs)
	load_model(kind)
	add_child(body)
	body.scale = Vector3.ONE * bs
	max_hp = d.hp * (0.4 if small else (12.0 if boss else 1.0)) * main.hp_mult
	hp = max_hp
	if elite != "":
		build_elite()
	build_bar()
	if kind == "bocek" and main.get("fx"):
		build_talk()
	if fly:
		position.y += 2.0
	if skip_rise:
		state = WALK
	else:
		body.position.y = -2.2


# ---------- Seckinler ----------
func build_elite() -> void:
	var l := OmniLight3D.new()
	l.omni_range = 5.0
	l.light_energy = 1.2
	l.position.y = 0.0 if fly else 1.2
	add_child(l)
	if elite == "kalkan":
		max_hp *= 1.2
		shield_max = max_hp * 1.1
		shield = shield_max
		l.light_color = Color(1.0, 0.8, 0.3)
		var m: StandardMaterial3D = VX.pbr(Color(1.0, 0.72, 0.15), 0.1, 0.3, 0.45, 0.2).duplicate()
		m.rim_enabled = true
		m.rim = 1.0
		m.cull_mode = BaseMaterial3D.CULL_BACK
		var r: float = max(d.r, d.h * 0.5) * bs + 0.35
		bubble = VX.add(self, VX.sphere_m(1.0, 12, 6), m, Vector3(0, 0.0 if fly else d.h * 0.5 * bs, 0), Vector3.ZERO, Vector3.ONE * r)
		bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		max_hp *= 1.9
		l.light_color = Color(0.3, 1.0, 0.4)
		var wood := VX.pbr(Color(0.4, 0.27, 0.14), 0.8)
		var green := VX.pbr(Color(0.35, 1.0, 0.45), 0.3, 0.0, 3.5)
		# sirtinda coban degnegi ve parlayan kure
		VX.add(self, VX.cyl_m(0.035, 0.045, 1.7), wood, Vector3(0.1, 1.45, -0.35), Vector3(-0.15, 0, -0.1))
		for k in 7:
			var a := PI * 1.35 * k / 6.0
			VX.add(self, VX.sphere_m(0.045, 8, 4), wood, Vector3(0.34 - cos(a) * 0.16, 2.3 + sin(a) * 0.2, -0.48))
		orb = VX.add(self, VX.sphere_m(0.13, 12, 6), green, Vector3(0.34, 2.28, -0.48))
		var halo := VX.add(self, VX.torus_m(0.9, 1.0), VX.glow(Color(0.3, 1.0, 0.4), 0.7, 0.5), Vector3(0, 0.08, 0), Vector3.ZERO, Vector3(1.1, 0.3, 1.1))
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hp = max_hp


## Kalkan hasari yutar; kirilinca yaratik kisa sure sersemler
func hit_shield(n: float, show_num: bool) -> void:
	shield -= n
	bar.visible = true
	bar_t = 4.0
	set_bar(clamp(shield / shield_max, 0.0, 1.0), Color(1.0, 0.8, 0.25))
	(bubble.material_override as StandardMaterial3D).emission_energy_multiplier = 2.2
	if show_num:
		main.on_hit(false)
		main.damage_number(center() + Vector3.UP * (0.4 + d.h * 0.3), n, "shield", get_instance_id())
		Sfx.at("kalkan", global_position, -8.0, 1.2)
	if shield <= 0.0:
		shield = 0.0
		bubble.queue_free()
		bubble = null
		set_bar(hp / max_hp, Color(0.95, 0.22, 0.15))
		slow_t = 1.5
		attack_cd = 1.5
		Sfx.at("kalkan_kir", global_position, 2.0)
		main.burst(center(), [Color(1.0, 0.8, 0.25), Color(1, 0.95, 0.7)], 34, true)


## Coban: 2.5 saniyede bir cevresindeki yaralilari iyilestirir
func tend(delta: float) -> void:
	heal_t -= delta
	orb.scale = Vector3.ONE * (1.0 + 0.5 * clamp(1.0 - heal_t / 2.5, 0.0, 1.0) + 0.1 * sin(t * 9.0))
	if heal_t > 0.0:
		return
	heal_t = 2.5
	var any := false
	for c in get_tree().get_nodes_in_group("creatures"):
		if c == self or c.boss or c.hp >= c.max_hp or c.center().distance_to(center()) > 13.0:
			continue
		any = true
		c.hp = min(c.max_hp, c.hp + c.max_hp * 0.3)
		if c.shield <= 0.0:
			c.set_bar(c.hp / c.max_hp, Color(0.3, 0.95, 0.4))
			c.bar.visible = true
			c.bar_t = 2.0
		main.beam(orb.global_position, c.center(), Color(0.3, 1.0, 0.45), 0.35)
		main.burst(c.center() + Vector3.UP * 0.5, [Color(0.35, 1.0, 0.45)], 8, true)
	if any:
		Sfx.at("iyiles", global_position, 0.0)


func set_bar(k: float, col: Color) -> void:
	bar_fill.scale.x = max(k, 0.001)
	bar_fill.position.x = -0.43 * (1.0 - k)
	(bar_fill.material_override as StandardMaterial3D).albedo_color = col


# ---------- Konusma (Doktur Bocegi) ----------
func build_talk() -> void:
	mouth = AudioStreamPlayer3D.new()
	mouth.stream = Sfx.streams["doktur"]
	mouth.bus = "Efekt"
	mouth.unit_size = 14.0
	mouth.max_distance = 70.0
	mouth.volume_db = 9.0 if Sfx.doktur_klip else 3.0
	mouth.position.y = 1.4
	add_child(mouth)
	talk_t = randf_range(0.3, 0.8)


func talk(delta: float) -> void:
	talk_t -= delta
	if talk_t <= 0.0 and not mouth.playing:
		# iki bocek ust uste bagirmasin, sirayla
		if get_tree().get_nodes_in_group("creatures").any(func(c): return c.mouth and c.mouth.playing):
			talk_t = 0.5
		else:
			talk_t = mouth.stream.get_length() + randf_range(0.8, 2.0)
			mouth.pitch_scale = randf_range(0.97, 1.05)
			mouth.play()


# ---------- Can cubugu ----------
func build_bar() -> void:
	bar = Node3D.new()
	bar.position.y = 0.8 if fly else d.h * bs + 0.55
	add_child(bar)
	var bgm := StandardMaterial3D.new()
	bgm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bgm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bgm.albedo_color = Color(0, 0, 0, 0.65)
	VX.add(bar, VX.boxmesh(Vector3(0.9, 0.11, 0.001)), bgm)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.albedo_color = Color(0.95, 0.22, 0.15)
	bar_fill = VX.add(bar, VX.boxmesh(Vector3(0.86, 0.07, 0.001)), fm, Vector3(0, 0, 0.01))
	for mi in bar.get_children():
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bar.visible = false


func _process(delta: float) -> void:
	if bubble:
		var bm := bubble.material_override as StandardMaterial3D
		bm.emission_energy_multiplier = move_toward(bm.emission_energy_multiplier, 0.45, delta * 8.0)
	if bar.visible:
		bar_t -= delta
		if bar_t <= 0:
			bar.visible = false
		else:
			var cam := get_viewport().get_camera_3d()
			if cam:
				bar.global_transform.basis = cam.global_transform.basis


func take_damage(n: float, cause := "hit", show_num := true) -> void:
	if dead or n <= 0:
		return
	if shield > 0.0:
		hit_shield(n, show_num)
		return
	if state == FROZEN:
		n *= 1.5
	hp -= n
	bar.visible = true
	bar_t = 4.0
	var k: float = clamp(hp / max_hp, 0.0, 1.0)
	set_bar(k, Color(0.95, 0.22, 0.15))
	if show_num:
		main.on_hit(hp <= 0)
		main.damage_number(center() + Vector3.UP * (0.4 + d.h * 0.3), n, cause, get_instance_id())
		if state == WALK and not fly:
			velocity *= 0.4
	if hp <= 0:
		die(cause)
	elif boss and not phase2 and hp < max_hp * 0.5:
		enrage()


# ---------- Model ----------
## Tur basina bir kez kurulan, parcalari birlestirilmis model: {"scene": PackedScene, "refs": p icindeki dugum yollari}
static var models := {}


func load_model(k: String) -> void:
	if not models.has(k):
		body = Node3D.new()
		p = {}
		build()
		models[k] = bake()
		body.free()
	body = models[k].scene.instantiate()
	p = {}
	var refs: Dictionary = models[k].refs
	for key in refs:
		if refs[key] is Array:
			p[key] = refs[key].map(func(path): return body.get_node(path))
		else:
			p[key] = body.get_node(refs[key])


## Oyun baslamadan tum turleri hazirlar, boylece ilk doguslar takilmaz
func prewarm() -> void:
	for k in DATA:
		if not models.has(k):
			kind = k
			load_model(k)
			body.free()


## Hareket etmeyen parcalari ayni eklem altinda tek mesh'e toplar ve sahne olarak paketler
func bake() -> Dictionary:
	var animated := []
	for key in p:
		if p[key] is Array:
			animated.append_array(p[key])
		else:
			animated.append(p[key])
	var joints: Array = [body] + body.find_children("*", "Node3D", true, false).filter(func(n): return n.get_child_count() > 0)
	for j in joints:
		var parts := []
		for c in j.get_children():
			if c is MeshInstance3D and not c in animated and c.get_child_count() == 0:
				parts.append(c)
		if parts.size() < 2:
			continue
		var merged := []
		for c in parts:
			merged.append([baked_mesh(c.mesh, c.transform), Transform3D(), c.material_override])
			j.remove_child(c)
			c.free()
		var mi := MeshInstance3D.new()
		mi.mesh = VX.merge(merged)
		j.add_child(mi)
	var all := body.find_children("*", "", true, false)
	for i in all.size():
		all[i].name = "n%d" % i
		all[i].owner = body
	var refs := {}
	for key in p:
		if p[key] is Array:
			refs[key] = p[key].map(func(n): return body.get_path_to(n))
		else:
			refs[key] = body.get_path_to(p[key])
	var ps := PackedScene.new()
	ps.pack(body)
	return {"scene": ps, "refs": refs}


## Donusumu kose noktalarina isler (esit olmayan olcekte normaller de dogru kalir)
func baked_mesh(mesh: Mesh, xf: Transform3D) -> ArrayMesh:
	var arr := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var nb := xf.basis.inverse().transposed()
	for i in v.size():
		v[i] = xf * v[i]
		n[i] = (nb * n[i]).normalized()
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TANGENT] = null
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


func S(r: float, m: Material, pos: Vector3, scl := Vector3.ONE, parent: Node3D = null, seg := 16) -> MeshInstance3D:
	return VX.add(parent if parent else body, VX.sphere_m(r, seg, seg / 2), m, pos, Vector3.ZERO, scl)


func C(top: float, bottom: float, h: float, m: Material, pos: Vector3, rot := Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	return VX.add(parent if parent else body, VX.cyl_m(top, bottom, h, 10), m, pos, rot)


func Bx(size: Vector3, m: Material, pos: Vector3, rot := Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	return VX.add(parent if parent else body, VX.boxmesh(size), m, pos, rot)


func pivot(pos: Vector3, parent: Node3D = null) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	(parent if parent else body).add_child(n)
	return n


func eye_pair(dx: float, y: float, z: float, r: float) -> void:
	var white := VX.pbr(Color(0.97, 0.97, 0.95), 0.15)
	var pupil := VX.pbr(Color(0.03, 0.03, 0.05), 0.05)
	for x in [-dx, dx]:
		S(r, white, Vector3(x, y, z))
		S(r * 0.5, pupil, Vector3(x, y, z + r * 0.75))


func build() -> void:
	match kind:
		"zip":
			p.out = S(0.55, VX.pbr(Color(1.0, 0.42, 0.72), 0.08, 0.0, 0.25, 0.72), Vector3(0, 0.48, 0), Vector3(1, 0.85, 1), null, 24)
			S(0.22, VX.pbr(Color(1.0, 0.2, 0.6), 0.3, 0.0, 3.0), Vector3(0, 0.45, -0.05))
			for k in 5:
				S(0.04 + k * 0.01, VX.pbr(Color(1, 1, 1), 0.1, 0.0, 0.5, 0.5), Vector3(sin(k * 2.3) * 0.25, 0.3 + k * 0.08, cos(k * 1.7) * 0.2))
			eye_pair(0.18, 0.62, 0.42, 0.1)
			Bx(Vector3(0.22, 0.035, 0.03), VX.pbr(Color(0.4, 0.05, 0.2), 0.3), Vector3(0, 0.38, 0.5))
		"bot":
			var rubber := VX.pbr(Color(0.08, 0.08, 0.08), 0.85)
			var steel := VX.pbr(Color(0.55, 0.58, 0.62), 0.3, 0.85)
			var paint := VX.pbr(Color(0.85, 0.45, 0.12), 0.45, 0.3)
			for x in [-0.33, 0.33]:
				Bx(Vector3(0.22, 0.3, 0.55), rubber, Vector3(x, 0.17, 0))
				for z in [-0.25, 0.25]:
					C(0.16, 0.16, 0.24, rubber, Vector3(x, 0.17, z), Vector3(0, 0, PI / 2))
					C(0.08, 0.08, 0.25, steel, Vector3(x, 0.17, z), Vector3(0, 0, PI / 2))
			Bx(Vector3(0.6, 0.3, 0.6), steel, Vector3(0, 0.48, 0))
			p.torso = pivot(Vector3(0, 0.6, 0))
			Bx(Vector3(0.72, 0.55, 0.55), paint, Vector3(0, 0.32, 0), Vector3.ZERO, p.torso)
			Bx(Vector3(0.5, 0.2, 0.02), VX.pbr(Color(0.1, 0.1, 0.1), 0.5), Vector3(0, 0.38, 0.28), Vector3.ZERO, p.torso)
			Bx(Vector3(0.44, 0.32, 0.4), steel, Vector3(0, 0.76, 0), Vector3.ZERO, p.torso)
			p.visor = Bx(Vector3(0.36, 0.07, 0.02), VX.pbr(Color(1.0, 0.15, 0.1), 0.3, 0.0, 5.0), Vector3(0, 0.78, 0.21), Vector3.ZERO, p.torso)
			C(0.012, 0.012, 0.4, steel, Vector3(0.13, 1.1, 0), Vector3.ZERO, p.torso)
			p.tip = S(0.035, VX.pbr(Color(1, 0.2, 0.1), 0.3, 0.0, 6.0), Vector3(0.13, 1.32, 0), Vector3.ONE, p.torso)
			for s in [-1.0, 1.0]:
				S(0.11, steel, Vector3(s * 0.43, 0.42, 0), Vector3.ONE, p.torso)
				C(0.05, 0.05, 0.38, steel, Vector3(s * 0.47, 0.22, 0.1), Vector3(0.5, 0, 0), p.torso)
				C(0.06, 0.06, 0.18, VX.pbr(Color(0.2, 0.2, 0.22), 0.4, 0.8), Vector3(s * 0.47, 0.05, 0.28), Vector3(PI / 2, 0, 0), p.torso)
				S(0.035, VX.pbr(Color(1, 0.2, 0.1), 0.3, 0.0, 4.0), Vector3(s * 0.47, 0.05, 0.38), Vector3.ONE, p.torso)
				C(0.04, 0.04, 0.22, rubber, Vector3(s * 0.16, 0.6, -0.32), Vector3.ZERO, p.torso)
		"viz":
			var chitin := VX.pbr(Color(0.16, 0.11, 0.07), 0.3)
			var yel := VX.pbr(Color(1.0, 0.76, 0.1), 0.35)
			S(0.2, chitin, Vector3.ZERO)
			S(0.15, chitin, Vector3(0, 0.02, 0.28))
			for x in [-0.09, 0.09]:
				S(0.08, VX.pbr(Color(0.9, 0.1, 0.05), 0.1, 0.0, 1.5), Vector3(x, 0.06, 0.35), Vector3(0.8, 1.1, 0.8))
				C(0.006, 0.008, 0.22, chitin, Vector3(x * 0.6, 0.2, 0.4), Vector3(0.6, 0, x * 2.0))
			p.abd = pivot(Vector3(0, -0.02, -0.15))
			var segs := [[0.2, yel, -0.15], [0.19, chitin, -0.33], [0.17, yel, -0.48], [0.13, chitin, -0.61]]
			for sg in segs:
				S(sg[0], sg[1], Vector3(0, -sg[2] * 0.12, sg[2]), Vector3(1, 0.95, 1.2), p.abd)
			C(0.0, 0.035, 0.18, chitin, Vector3(0, -0.1, -0.78), Vector3(-PI / 2, 0, 0), p.abd)
			var wing := VX.pbr(Color(0.85, 0.92, 1.0), 0.1, 0.2, 0.0, 0.35)
			p.w = []
			for s in [-1.0, 1.0]:
				var wp := pivot(Vector3(s * 0.1, 0.17, 0.02))
				Bx(Vector3(0.55, 0.004, 0.18), wing, Vector3(s * 0.3, 0, -0.04), Vector3(0, s * 0.2, 0), wp)
				Bx(Vector3(0.4, 0.004, 0.13), wing, Vector3(s * 0.24, -0.01, -0.18), Vector3(0, s * 0.5, 0), wp)
				p.w.append(wp)
				for k in 3:
					C(0.01, 0.01, 0.35, chitin, Vector3(s * 0.12, -0.2, 0.08 - k * 0.12), Vector3(0, 0, s * 0.4))
		"kaya":
			var rock := VX.tri(Color(0.42, 0.39, 0.36), 0.95, 0.6)
			var lava := VX.pbr(Color(1.0, 0.42, 0.08), 0.5, 0.0, 5.0)
			var moss := VX.pbr(Color(0.24, 0.36, 0.14), 1.0)
			p.l = []
			for s in [-1.0, 1.0]:
				var lp := pivot(Vector3(s * 0.32, 0.7, 0))
				VX.add(lp, VX.rock_mesh(0), rock, Vector3(0, -0.35, 0), Vector3.ZERO, Vector3(0.3, 0.45, 0.3))
				VX.add(lp, VX.rock_mesh(1), rock, Vector3(0, -0.62, 0.06), Vector3.ZERO, Vector3(0.28, 0.2, 0.36))
				p.l.append(lp)
			VX.add(body, VX.rock_mesh(2), rock, Vector3(0, 1.25, 0), Vector3(0, 0.5, 0), Vector3(0.75, 0.85, 0.6))
			VX.add(body, VX.rock_mesh(3), rock, Vector3(0.3, 1.6, -0.1), Vector3.ZERO, Vector3(0.4, 0.4, 0.4))
			VX.add(body, VX.rock_mesh(1), rock, Vector3(-0.32, 1.55, -0.05), Vector3.ZERO, Vector3(0.38, 0.38, 0.38))
			Bx(Vector3(0.5, 0.05, 0.06), lava, Vector3(0.05, 1.2, 0.43), Vector3(0, 0, 0.4))
			Bx(Vector3(0.35, 0.04, 0.06), lava, Vector3(-0.12, 1.0, 0.42), Vector3(0, 0, -0.7))
			Bx(Vector3(0.25, 0.04, 0.06), lava, Vector3(0.18, 1.45, 0.4), Vector3(0, 0, -0.3))
			VX.add(body, VX.rock_mesh(0), rock, Vector3(0, 1.98, 0.12), Vector3.ZERO, Vector3(0.32, 0.3, 0.32))
			for x in [-0.1, 0.1]:
				Bx(Vector3(0.09, 0.04, 0.03), lava, Vector3(x, 2.0, 0.42))
			S(0.3, moss, Vector3(0, 1.92, -0.1), Vector3(1.6, 0.35, 1.3), null, 10)
			p.a = []
			for s in [-1.0, 1.0]:
				var ap := pivot(Vector3(s * 0.75, 1.55, 0))
				VX.add(ap, VX.rock_mesh(2), rock, Vector3(0, -0.25, 0), Vector3.ZERO, Vector3(0.26, 0.3, 0.26))
				VX.add(ap, VX.rock_mesh(3), rock, Vector3(0.02, -0.72, 0.08), Vector3.ZERO, Vector3(0.34, 0.32, 0.34))
				Bx(Vector3(0.04, 0.2, 0.05), lava, Vector3(0, -0.5, 0.2), Vector3.ZERO, ap)
				p.a.append(ap)
			var l := OmniLight3D.new()
			l.light_color = Color(1, 0.5, 0.2)
			l.light_energy = 0.8
			l.omni_range = 3.0
			l.position = Vector3(0, 1.3, 0.8)
			body.add_child(l)
		"kiv":
			p.core = S(0.3, VX.pbr(Color(1.0, 0.45, 0.08), 0.5, 0.0, 5.0), Vector3(0, 0.9, 0))
			S(0.18, VX.pbr(Color(1.0, 0.9, 0.5), 0.5, 0.0, 9.0), Vector3(0, 0.9, 0.08))
			for x in [-0.1, 0.1]:
				Bx(Vector3(0.07, 0.11, 0.03), VX.pbr(Color(0.02, 0.02, 0.02), 0.6), Vector3(x, 0.95, 0.29))
			p.orb = pivot(Vector3(0, 0.9, 0))
			for k in 6:
				var a := k * TAU / 6.0
				VX.add(p.orb, VX.rock_mesh(k % 4), VX.pbr(Color(0.12, 0.08, 0.06), 0.9), Vector3(cos(a) * 0.5, sin(k * 1.3) * 0.25, sin(a) * 0.5), Vector3.ZERO, Vector3.ONE * 0.09)
			var fp := CPUParticles3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(0.65, 0.65)
			var fm := VX.glow(Color(1.0, 0.45, 0.1), 1.5).duplicate()
			fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			fm.albedo_texture = VX.soft_tex()
			fm.vertex_color_use_as_albedo = true
			q.material = fm
			fp.mesh = q
			fp.amount = 36
			fp.lifetime = 0.6
			fp.local_coords = false
			fp.direction = Vector3.UP
			fp.spread = 20.0
			fp.gravity = Vector3(0, 3.5, 0)
			fp.initial_velocity_min = 0.3
			fp.initial_velocity_max = 1.0
			fp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			fp.emission_sphere_radius = 0.3
			var gr := Gradient.new()
			gr.set_color(0, Color(1, 0.85, 0.35, 1))
			gr.set_color(1, Color(1, 0.15, 0.02, 0))
			fp.color_ramp = gr
			fp.position = Vector3(0, 0.9, 0)
			body.add_child(fp)
			p.light = OmniLight3D.new()
			p.light.light_color = Color(1, 0.55, 0.2)
			p.light.light_energy = 2.0
			p.light.omni_range = 6.0
			p.light.position = Vector3(0, 1.0, 0)
			body.add_child(p.light)
		"orm":
			var shell := VX.pbr(Color(0.13, 0.09, 0.16), 0.3, 0.1)
			var leg_m := VX.pbr(Color(0.08, 0.06, 0.09), 0.45)
			S(0.42, shell, Vector3(0, 0.6, -0.38), Vector3(1, 0.85, 1.2))
			Bx(Vector3(0.12, 0.02, 0.25), VX.pbr(Color(1, 0.1, 0.1), 0.3, 0.0, 3.0), Vector3(0, 0.95, -0.38))
			S(0.26, shell, Vector3(0, 0.52, 0.08))
			S(0.17, shell, Vector3(0, 0.5, 0.32))
			for e in [[-0.06, 0.56], [0.06, 0.56], [-0.11, 0.5], [0.11, 0.5], [-0.04, 0.46], [0.04, 0.46]]:
				S(0.032, VX.pbr(Color(1, 0.1, 0.08), 0.1, 0.0, 4.0), Vector3(e[0], e[1], 0.46))
			for x in [-0.05, 0.05]:
				C(0.0, 0.022, 0.13, VX.pbr(Color(0.9, 0.85, 0.75), 0.4), Vector3(x, 0.38, 0.45), Vector3(PI, 0, 0))
			p.l = []
			for s in [-1.0, 1.0]:
				for i in 4:
					var hip := pivot(Vector3(s * 0.2, 0.55, 0.22 - i * 0.14))
					hip.set_meta("base", s * (0.5 - i * 0.33))
					hip.set_meta("side", s)
					hip.rotation.y = hip.get_meta("base")
					var up := pivot(Vector3.ZERO, hip)
					up.rotation.z = s * 0.75
					C(0.03, 0.04, 0.5, leg_m, Vector3(s * 0.25, 0, 0), Vector3(0, 0, PI / 2), up)
					var knee := pivot(Vector3(s * 0.5, 0, 0), up)
					knee.rotation.z = -s * 2.0
					C(0.015, 0.03, 0.6, leg_m, Vector3(s * 0.3, 0, 0), Vector3(0, 0, PI / 2), knee)
					p.l.append(up)

		"bocek":
			# ayakta kosan, kollarini sallayan, basi sargili telasli hamam bocegi
			var shell := VX.pbr(Color(0.36, 0.16, 0.06), 0.18, 0.15)
			var dark := VX.pbr(Color(0.2, 0.09, 0.04), 0.4)
			var belly := VX.pbr(Color(0.72, 0.45, 0.22), 0.5)
			var gauze := VX.pbr(Color(0.96, 0.95, 0.9), 0.9)
			var cross := VX.pbr(Color(0.9, 0.08, 0.08), 0.5, 0.0, 0.6)
			p.l = []
			p.a = []
			for s in [-1.0, 1.0]:
				var leg := pivot(Vector3(s * 0.15, 0.62, 0))
				C(0.045, 0.06, 0.36, dark, Vector3(0, -0.17, 0.03), Vector3(-0.2, 0, 0), leg)
				C(0.025, 0.04, 0.34, dark, Vector3(0, -0.44, 0.02), Vector3(0.25, 0, 0), leg)
				Bx(Vector3(0.09, 0.05, 0.2), dark, Vector3(0, -0.6, 0.08), Vector3.ZERO, leg)
				p.l.append(leg)
			S(0.34, belly, Vector3(0, 0.95, 0.03), Vector3(0.85, 1.25, 0.7))
			for k in 4:
				Bx(Vector3(0.42 - absf(k - 1.5) * 0.05, 0.02, 0.05), dark, Vector3(0, 0.7 + k * 0.15, 0.24 - absf(k - 1.5) * 0.02))
			for s in [-1.0, 1.0]:
				VX.add(body, VX.sphere_m(0.34), shell, Vector3(s * 0.12, 0.95, -0.16), Vector3(0.08, 0, s * 0.1), Vector3(0.7, 1.5, 0.5))
				for k in 2:
					var arm := pivot(Vector3(s * 0.24, 1.22 - k * 0.24, 0.06))
					arm.rotation.z = s * (0.9 - k * 0.5)
					C(0.03, 0.04, 0.36, dark, Vector3(s * 0.17, 0, 0), Vector3(0, 0, PI / 2), arm)
					C(0.018, 0.03, 0.32, dark, Vector3(s * 0.36, 0.14, 0), Vector3(0, 0, -s * 0.35), arm)
					p.a.append(arm)
			S(0.27, shell, Vector3(0, 1.55, 0.04), Vector3(1.0, 0.95, 0.9))
			for s in [-1.0, 1.0]:
				S(0.12, VX.pbr(Color(0.98, 0.98, 0.95), 0.1), Vector3(s * 0.11, 1.6, 0.23))
				S(0.045, VX.pbr(Color(0.02, 0.02, 0.02), 0.05), Vector3(s * 0.1, 1.59, 0.335))
				Bx(Vector3(0.15, 0.03, 0.03), dark, Vector3(s * 0.12, 1.745, 0.25), Vector3(0, 0, -s * 0.45))
				C(0.008, 0.014, 0.5, dark, Vector3(s * 0.15, 1.99, 0.02), Vector3(0.15, 0, -s * 0.35))
				C(0.004, 0.008, 0.45, dark, Vector3(s * 0.34, 2.36, -0.08), Vector3(-0.5, 0, -s * 0.6))
			p.mouth = S(0.085, VX.pbr(Color(0.25, 0.02, 0.03), 0.6), Vector3(0, 1.41, 0.25), Vector3(1.0, 1.0, 0.5))
			VX.add(body, VX.cyl_m(0.262, 0.275, 0.1, 16), gauze, Vector3(0, 1.75, 0.02), Vector3(0.12, 0, 0.12))
			Bx(Vector3(0.1, 0.03, 0.02), cross, Vector3(0.02, 1.76, 0.285))
			Bx(Vector3(0.03, 0.1, 0.02), cross, Vector3(0.02, 1.76, 0.285))

		"penguen":
			var coat := VX.pbr(Color(0.07, 0.09, 0.13), 0.35)
			var tummy := VX.pbr(Color(0.95, 0.96, 0.98), 0.6)
			var beak := VX.pbr(Color(1.0, 0.55, 0.08), 0.5)
			var scarf := VX.pbr(Color(0.85, 0.1, 0.12), 0.85)
			S(0.42, coat, Vector3(0, 0.6, 0), Vector3(0.95, 1.35, 0.9))
			S(0.36, tummy, Vector3(0, 0.56, 0.12), Vector3(0.88, 1.25, 0.82))
			S(0.28, coat, Vector3(0, 1.2, 0.02))
			for s in [-1.0, 1.0]:
				S(0.13, tummy, Vector3(s * 0.1, 1.22, 0.19), Vector3(0.9, 1.1, 0.5))
				S(0.045, VX.pbr(Color(0.02, 0.02, 0.02), 0.05), Vector3(s * 0.1, 1.24, 0.255))
				Bx(Vector3(0.13, 0.03, 0.03), coat, Vector3(s * 0.1, 1.33, 0.25), Vector3(0, 0, s * 0.45))
			C(0.0, 0.075, 0.24, beak, Vector3(0, 1.14, 0.36), Vector3(PI / 2, 0, 0))
			VX.add(body, VX.torus_m(0.2, 0.31), scarf, Vector3(0, 0.99, 0.02))
			Bx(Vector3(0.12, 0.36, 0.05), scarf, Vector3(0.14, 0.8, 0.36), Vector3(-0.15, 0, 0.15))
			p.a = []
			p.l = []
			for s in [-1.0, 1.0]:
				var fin := pivot(Vector3(s * 0.36, 0.88, 0))
				VX.add(fin, VX.sphere_m(0.2, 10, 6), coat, Vector3(s * 0.05, -0.22, 0), Vector3.ZERO, Vector3(0.28, 1.35, 0.7))
				p.a.append(fin)
				var foot := pivot(Vector3(s * 0.17, 0.08, 0.05))
				VX.add(foot, VX.sphere_m(0.14, 10, 5), beak, Vector3(0, 0, 0.1), Vector3.ZERO, Vector3(0.85, 0.35, 1.35))
				p.l.append(foot)
		"kartop":
			var snow := VX.tri(Color(0.93, 0.96, 1.0), 0.8, 0.9)
			p.ball = pivot(Vector3(0, 0.72, 0))
			VX.add(p.ball, VX.rock_mesh(1), snow, Vector3.ZERO, Vector3.ZERO, Vector3(0.74, 1.02, 0.74))
			VX.add(p.ball, VX.sphere_m(0.64, 14, 8), snow, Vector3.ZERO)
			for k in 6:
				var a := k * 2.1
				VX.add(p.ball, VX.boxmesh(Vector3(0.05, 0.05, 0.42)), VX.pbr(Color(0.3, 0.2, 0.12), 0.9), Vector3(cos(a) * 0.6, sin(k * 1.3) * 0.45, sin(a) * 0.6), Vector3(a, k, 0))
			# yuz donmez, topun onunde kayar
			for s in [-1.0, 1.0]:
				S(0.15, VX.pbr(Color(0.05, 0.1, 0.18), 0.4), Vector3(s * 0.23, 0.88, 0.62), Vector3(1, 1.1, 0.4))
				S(0.07, VX.pbr(Color(0.4, 0.85, 1.0), 0.2, 0.0, 4.0), Vector3(s * 0.23, 0.87, 0.69))
				Bx(Vector3(0.3, 0.07, 0.06), VX.pbr(Color(0.25, 0.16, 0.1), 0.9), Vector3(s * 0.24, 1.06, 0.64), Vector3(0, 0, s * 0.5))
			Bx(Vector3(0.36, 0.07, 0.05), VX.pbr(Color(0.05, 0.1, 0.18), 0.5), Vector3(0, 0.58, 0.7))
		"buzcu":
			var ice_m := VX.pbr(Color(0.45, 0.78, 1.0), 0.08, 0.1, 0.35, 0.85)
			var core := VX.pbr(Color(0.5, 0.9, 1.0), 0.2, 0.0, 4.0)
			C(0.42, 0.0, 0.8, ice_m, Vector3(0, 0.55, 0))
			C(0.0, 0.42, 0.75, ice_m, Vector3(0, 1.32, 0))
			S(0.17, core, Vector3(0, 0.95, 0.12))
			S(0.2, ice_m, Vector3(0, 1.62, 0.04), Vector3(1, 1.2, 1))
			p.visor = Bx(Vector3(0.26, 0.05, 0.04), core, Vector3(0, 1.64, 0.22))
			for k in 5:
				var a := -0.9 + k * 0.45
				C(0.0, 0.05, 0.4 - absf(k - 2) * 0.07, ice_m, Vector3(sin(a) * 0.22, 1.9 + cos(a) * 0.08, 0), Vector3(0, 0, -a))
			p.orb = pivot(Vector3(0, 1.0, 0))
			for k in 6:
				var a := k * TAU / 6.0
				VX.add(p.orb, VX.cyl_m(0.0, 0.07, 0.42, 5), ice_m, Vector3(cos(a) * 0.72, sin(k * 1.7) * 0.2, sin(a) * 0.72), Vector3(0.3, a, 0))
		"yeti":
			var fur := VX.tri(Color(0.9, 0.94, 1.0), 0.95, 1.2)
			var skin := VX.pbr(Color(0.28, 0.46, 0.68), 0.6)
			var horn := VX.pbr(Color(0.35, 0.28, 0.22), 0.5)
			var glow_b := VX.pbr(Color(0.35, 0.8, 1.0), 0.2, 0.0, 5.0)
			p.l = []
			p.a = []
			for s in [-1.0, 1.0]:
				var leg := pivot(Vector3(s * 0.32, 0.72, 0))
				VX.add(leg, VX.rock_mesh(0), fur, Vector3(0, -0.28, 0), Vector3.ZERO, Vector3(0.3, 0.52, 0.32))
				VX.add(leg, VX.sphere_m(0.22, 10, 6), skin, Vector3(0, -0.64, 0.12), Vector3.ZERO, Vector3(1, 0.42, 1.5))
				p.l.append(leg)
			VX.add(body, VX.rock_mesh(2), fur, Vector3(0, 1.3, 0), Vector3(0, 0.4, 0), Vector3(0.76, 1.0, 0.6))
			S(0.34, skin, Vector3(0, 1.28, 0.36), Vector3(1.0, 1.15, 0.45))
			VX.add(body, VX.rock_mesh(1), fur, Vector3(0, 1.98, 0.12), Vector3.ZERO, Vector3(0.4, 0.5, 0.38))
			S(0.25, skin, Vector3(0, 1.93, 0.34), Vector3(1.05, 0.95, 0.55))
			for s in [-1.0, 1.0]:
				S(0.055, glow_b, Vector3(s * 0.1, 1.99, 0.47))
				Bx(Vector3(0.18, 0.06, 0.08), fur, Vector3(s * 0.11, 2.08, 0.46), Vector3(0, 0, s * 0.35))
				C(0.05, 0.085, 0.3, horn, Vector3(s * 0.36, 2.22, 0.08), Vector3(0, 0, -s * 1.1))
				C(0.0, 0.05, 0.3, horn, Vector3(s * 0.5, 2.42, 0.08), Vector3(0, 0, -s * 0.1))
				C(0.0, 0.03, 0.12, VX.pbr(Color(0.98, 0.97, 0.9), 0.3), Vector3(s * 0.09, 1.86, 0.47))
			Bx(Vector3(0.28, 0.05, 0.04), VX.pbr(Color(0.1, 0.02, 0.05), 0.7), Vector3(0, 1.81, 0.46))
			for s in [-1.0, 1.0]:
				var arm := pivot(Vector3(s * 0.72, 1.72, 0))
				VX.add(arm, VX.rock_mesh(3), fur, Vector3(s * 0.04, -0.3, 0), Vector3.ZERO, Vector3(0.28, 0.56, 0.28))
				VX.add(arm, VX.rock_mesh(0), fur, Vector3(s * 0.04, -0.86, 0.08), Vector3.ZERO, Vector3(0.27, 0.5, 0.28))
				VX.add(arm, VX.sphere_m(0.24, 10, 6), skin, Vector3(s * 0.04, -1.2, 0.12))
				for k in 3:
					VX.add(arm, VX.cyl_m(0.0, 0.045, 0.2, 6), horn, Vector3(s * 0.04 + (k - 1) * 0.12, -1.36, 0.24), Vector3(-2.5, 0, 0))
				p.a.append(arm)

		"kopek":
			var shell := VX.pbr(Color(0.5, 0.55, 0.62), 0.4, 0.2)
			var joint := VX.pbr(Color(0.05, 0.05, 0.06), 0.7)
			var trim := VX.pbr(Color(1.0, 0.6, 0.08), 0.45, 0.0, 1.2)
			var red := VX.pbr(Color(1.0, 0.12, 0.08), 0.3, 0.0, 6.0)
			Bx(Vector3(0.42, 0.34, 1.0), shell, Vector3(0, 0.72, 0))
			Bx(Vector3(0.44, 0.08, 0.5), trim, Vector3(0, 0.86, -0.05))
			Bx(Vector3(0.3, 0.2, 0.3), joint, Vector3(0, 0.82, 0.55))
			Bx(Vector3(0.36, 0.28, 0.42), shell, Vector3(0, 0.98, 0.74))
			Bx(Vector3(0.32, 0.07, 0.03), red, Vector3(0, 1.02, 0.96))
			Bx(Vector3(0.28, 0.06, 0.3), joint, Vector3(0, 0.82, 0.86), Vector3(0.18, 0, 0))
			for s in [-1.0, 1.0]:
				C(0.0, 0.06, 0.22, shell, Vector3(s * 0.13, 1.2, 0.64))
				for k in 3:
					C(0.0, 0.02, 0.08, VX.pbr(Color(0.85, 0.87, 0.9), 0.2, 0.8), Vector3(s * (0.04 + k * 0.045), 0.87, 0.97), Vector3(PI, 0, 0))
			C(0.02, 0.035, 0.4, joint, Vector3(0, 0.95, -0.6), Vector3(-0.8, 0, 0))
			S(0.05, red, Vector3(0, 1.1, -0.74))
			p.l = []
			for z in [0.36, -0.36]:
				for s in [-1.0, 1.0]:
					var leg := pivot(Vector3(s * 0.26, 0.7, z))
					VX.add(leg, VX.boxmesh(Vector3(0.12, 0.4, 0.16)), shell, Vector3(0, -0.16, -0.05), Vector3(0.35, 0, 0))
					VX.add(leg, VX.cyl_m(0.045, 0.035, 0.4, 8), joint, Vector3(0, -0.48, -0.04), Vector3(-0.35, 0, 0))
					VX.add(leg, VX.sphere_m(0.07, 8, 5), joint, Vector3(0, -0.64, 0.03))
					p.l.append(leg)
		"drone":
			var hull := VX.pbr(Color(0.5, 0.55, 0.62), 0.4, 0.2)
			var arm_m := VX.pbr(Color(0.06, 0.06, 0.07), 0.6)
			var eye := VX.pbr(Color(1.0, 0.12, 0.08), 0.2, 0.0, 7.0)
			S(0.3, hull, Vector3.ZERO, Vector3(1, 0.55, 1.15))
			Bx(Vector3(0.2, 0.05, 0.5), VX.pbr(Color(1.0, 0.6, 0.08), 0.45, 0.0, 1.2), Vector3(0, 0.14, 0))
			p.visor = S(0.12, eye, Vector3(0, -0.03, 0.3))
			C(0.03, 0.03, 0.3, arm_m, Vector3(0, -0.2, 0.2), Vector3(PI / 2, 0, 0))
			S(0.03, VX.pbr(Color(0.2, 1.0, 0.4), 0.3, 0.0, 5.0), Vector3(0, 0.05, -0.34))
			p.w = []
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					VX.add(body, VX.cyl_m(0.03, 0.03, 0.5, 6), arm_m, Vector3(sx * 0.3, 0.03, sz * 0.3), Vector3(PI / 2, atan2(sx, sz), 0))
					VX.add(body, VX.torus_m(0.2, 0.23), arm_m, Vector3(sx * 0.47, 0.08, sz * 0.47))
					var rot := pivot(Vector3(sx * 0.47, 0.1, sz * 0.47))
					VX.add(rot, VX.boxmesh(Vector3(0.4, 0.01, 0.05)), hull)
					VX.add(rot, VX.boxmesh(Vector3(0.05, 0.01, 0.4)), hull)
					p.w.append(rot)
		"patlak":
			var drum := VX.pbr(Color(0.95, 0.62, 0.06), 0.45, 0.2)
			var blk := VX.pbr(Color(0.05, 0.05, 0.05), 0.6)
			var eye2 := VX.pbr(Color(1.0, 0.15, 0.05), 0.2, 0.0, 6.0)
			C(0.36, 0.36, 0.8, drum, Vector3(0, 0.72, 0))
			for y in [0.42, 0.72, 1.02]:
				C(0.375, 0.375, 0.07, blk, Vector3(0, y, 0))
			C(0.26, 0.33, 0.12, blk, Vector3(0, 1.17, 0))
			for s in [-1.0, 1.0]:
				S(0.09, VX.pbr(Color(0.95, 0.95, 0.9), 0.2), Vector3(s * 0.14, 0.88, 0.33))
				S(0.045, eye2, Vector3(s * 0.14, 0.88, 0.41))
				Bx(Vector3(0.17, 0.04, 0.04), blk, Vector3(s * 0.15, 0.99, 0.37), Vector3(0, 0, s * 0.5))
				for k in 2:
					C(0.17, 0.17, 0.12, blk, Vector3(s * 0.34, 0.18, -0.2 + k * 0.4), Vector3(0, 0, PI / 2))
			Bx(Vector3(0.6, 0.12, 0.6), blk, Vector3(0, 0.26, 0))
			for k in 4:
				Bx(Vector3(0.07, 0.03, 0.03), VX.pbr(Color(0.9, 0.9, 0.85), 0.3), Vector3(-0.12 + k * 0.08, 0.6, 0.36))
			p.fuse = S(0.11, eye2, Vector3(0, 1.32, 0))
		"dev":
			var plate := VX.tri(Color(0.36, 0.4, 0.46), 0.4, 0.7, 0.6)
			var dark := VX.pbr(Color(0.07, 0.08, 0.1), 0.5, 0.5)
			var yel2 := VX.pbr(Color(0.95, 0.62, 0.06), 0.45, 0.2)
			var hot := VX.pbr(Color(1.0, 0.55, 0.1), 0.3, 0.0, 6.0)
			p.l = []
			p.a = []
			for s in [-1.0, 1.0]:
				var leg := pivot(Vector3(s * 0.36, 0.85, 0))
				VX.add(leg, VX.boxmesh(Vector3(0.34, 0.5, 0.4)), plate, Vector3(0, -0.22, 0))
				VX.add(leg, VX.cyl_m(0.11, 0.11, 0.4, 8), dark, Vector3(0, -0.48, 0))
				VX.add(leg, VX.boxmesh(Vector3(0.42, 0.22, 0.66)), yel2, Vector3(0, -0.74, 0.08))
				p.l.append(leg)
			Bx(Vector3(0.8, 0.28, 0.5), dark, Vector3(0, 0.95, 0))
			Bx(Vector3(1.25, 0.85, 0.8), plate, Vector3(0, 1.48, 0))
			Bx(Vector3(1.0, 0.12, 0.82), yel2, Vector3(0, 1.2, 0.01))
			C(0.2, 0.2, 0.06, dark, Vector3(0, 1.55, 0.41), Vector3(PI / 2, 0, 0))
			C(0.15, 0.15, 0.08, hot, Vector3(0, 1.55, 0.42), Vector3(PI / 2, 0, 0))
			Bx(Vector3(0.52, 0.38, 0.5), plate, Vector3(0, 2.08, 0.08))
			Bx(Vector3(0.42, 0.09, 0.04), hot, Vector3(0, 2.12, 0.34))
			Bx(Vector3(0.36, 0.08, 0.04), dark, Vector3(0, 1.97, 0.34))
			for s in [-1.0, 1.0]:
				C(0.08, 0.1, 0.5, dark, Vector3(s * 0.38, 2.05, -0.34))
				S(0.09, hot, Vector3(s * 0.38, 2.31, -0.34))
				var arm := pivot(Vector3(s * 0.82, 1.78, 0))
				VX.add(arm, VX.sphere_m(0.28, 10, 6), yel2, Vector3(s * 0.02, 0, 0))
				VX.add(arm, VX.cyl_m(0.1, 0.1, 0.6, 8), dark, Vector3(s * 0.06, -0.42, 0))
				VX.add(arm, VX.boxmesh(Vector3(0.36, 0.62, 0.42)), plate, Vector3(s * 0.06, -0.85, 0.06))
				for k in 3:
					VX.add(arm, VX.boxmesh(Vector3(0.09, 0.3, 0.12)), dark, Vector3(s * 0.06 + (k - 1) * 0.13, -1.28, 0.1))
				p.a.append(arm)


func anim(T: float) -> void:
	match kind:
		"zip":
			var c := cos(T * 14.0)
			body.position.y = abs(sin(T * 7.0)) * 0.35 * bs
			body.scale = bs * Vector3(1.0 + 0.08 * c, 1.0 - 0.1 * c, 1.0 + 0.08 * c)
		"bot":
			p.torso.rotation.z = sin(T * 9.0) * 0.03
			p.tip.visible = sin(T * 6.0) > 0
		"viz":
			body.position.y = sin(T * 3.0) * 0.2
			p.w[0].rotation.z = sin(T * 45.0) * 0.7
			p.w[1].rotation.z = -sin(T * 45.0) * 0.7
			p.abd.rotation.x = sin(T * 4.0) * 0.15
		"kaya":
			for j in 2:
				p.l[j].rotation.x = sin(T * 4.0 + j * PI) * 0.5
				p.a[j].rotation.x = -sin(T * 4.0 + j * PI) * 0.4
			body.rotation.z = sin(T * 4.0) * 0.04
		"kiv":
			p.core.scale = Vector3.ONE * (1.0 + 0.08 * sin(T * 12.0))
			p.orb.rotation.y = T * 2.5
			p.light.light_energy = 1.6 + randf() * 0.8
			body.position.y = 0.1 + sin(T * 4.0) * 0.08
		"orm":
			for i in p.l.size():
				var up: Node3D = p.l[i]
				var hip := up.get_parent() as Node3D
				var s: float = hip.get_meta("side")
				var ph2: float = T * 18.0 + (i % 4) * 1.6 + (0.0 if s > 0 else PI)
				hip.rotation.y = hip.get_meta("base") + sin(ph2) * 0.3
				up.rotation.z = s * (0.75 + max(0.0, cos(ph2)) * 0.3)

		"bocek":
			for j in 2:
				p.l[j].rotation.x = sin(T * 17.0 + j * PI) * 0.95
			for j in 4:
				var s: float = -1.0 if j < 2 else 1.0
				p.a[j].rotation.z = s * (0.75 - (j % 2) * 0.4 + sin(T * 21.0 + j * 1.9) * 0.5)
				p.a[j].rotation.x = cos(T * 19.0 + j) * 0.4
			p.mouth.scale = Vector3(1.0, 0.4 + absf(sin(T * 16.0)) * 1.1, 0.5) if mouth and mouth.playing else Vector3(1.0, 0.35, 0.5)
			body.rotation.z = sin(T * 17.0) * 0.1
			body.position.y = absf(sin(T * 17.0)) * 0.07

		"penguen":
			body.rotation.z = sin(T * 11.0) * 0.16
			body.position.y = absf(sin(T * 11.0)) * 0.06
			for j in 2:
				var s: float = -1.0 if j == 0 else 1.0
				p.l[j].rotation.x = sin(T * 11.0 + j * PI) * 0.6
				p.a[j].rotation.z = s * (0.35 + absf(sin(T * 11.0)) * 0.5)
		"kartop":
			p.ball.rotation.x += 0.16 if main.ai_paused else Vector2(velocity.x, velocity.z).length() * get_physics_process_delta_time() / 0.7
			body.position.y = absf(sin(T * 9.0)) * 0.08
		"buzcu":
			p.orb.rotation.y = T * 2.2
			body.position.y = 0.18 + sin(T * 2.6) * 0.12
		"yeti":
			for j in 2:
				p.l[j].rotation.x = sin(T * 4.6 + j * PI) * 0.55
				p.a[j].rotation.x = -sin(T * 4.6 + j * PI) * 0.6
			body.rotation.z = sin(T * 4.6) * 0.06
		"kopek":
			for j in 4:
				p.l[j].rotation.x = sin(T * 16.0 + (0.0 if j in [0, 3] else PI)) * 0.75
			body.position.y = absf(sin(T * 16.0)) * 0.06
		"drone":
			for j in 4:
				p.w[j].rotation.y = T * 45.0 * (1.0 if j % 2 == 0 else -1.0)
			body.position.y = sin(T * 3.2) * 0.12
			body.rotation.x = 0.15
		"patlak":
			body.rotation.z = sin(T * 13.0) * 0.12
			body.position.y = absf(sin(T * 13.0)) * 0.05
			p.fuse.visible = sin(T * 12.0) > 0.0
		"dev":
			for j in 2:
				p.l[j].rotation.x = sin(T * 4.2 + j * PI) * 0.5
				p.a[j].rotation.x = -sin(T * 4.2 + j * PI) * 0.45
			body.position.y = absf(sin(T * 4.2)) * 0.05


# ---------- Davranis ----------
func center() -> Vector3:
	return global_position + (Vector3.ZERO if fly else Vector3.UP * d.h * 0.5 * bs)


func chest() -> Vector3:
	return player.global_position + Vector3.UP * 1.1


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	attack_cd -= delta
	slow_t -= delta
	steer_t -= delta
	var T := Time.get_ticks_msec() / 1000.0 + ph
	if mouth:
		talk(delta)
	if main.ai_paused:
		anim(T)
		return
	match state:
		RISE:
			body.position.y = lerp(-2.2, 0.0, clamp(t / 0.9, 0.0, 1.0))
			face_player()
			if t >= 0.9:
				state = WALK
				t = 0.0
		WALK:
			anim(T)
			if boss:
				boss_throw(delta)
			walk(delta)
		WINDUP:
			windup(delta, T)
		LUNGE:
			lunge(delta)
		FROZEN:
			velocity.x = 0
			velocity.z = 0
			if not is_on_floor():
				velocity.y -= 20.0 * delta
			move_and_slide()
			if t >= freeze_time:
				unfreeze()
		KNOCK:
			velocity.y -= 20.0 * delta
			move_and_slide()
			body.rotation.x += 8.0 * delta
			body.rotation.z += 3.0 * delta
			if impact and t > 0.12 and is_on_wall():
				impact = false
				velocity.x *= -0.3
				velocity.z *= -0.3
				take_damage(25.0, "knock")
				if dead:
					return
			if (t > 0.35 and is_on_floor()) or t >= knock_time:
				if fall_dmg > 0:
					var fd := fall_dmg
					fall_dmg = 0.0
					take_damage(fd, "knock")
					if dead:
						return
				body.rotation = Vector3.ZERO
				state = WALK
				t = 0.0
		ZAP:
			body.visible = int(t * 30.0) % 2 == 0
			if randf() < 0.3:
				main.burst(global_position + Vector3(0, randf() * 1.2, 0), [Color(1, .95, .4)], 3, true)
			if t > 0.6:
				body.visible = true
				state = WALK
				t = 0.0
	if chill > 0:
		chill_t -= delta
		if chill_t <= 0:
			chill = max(0.0, chill - 1.0)
			chill_t = 1.2
	if MapB.fell(global_position):
		die("fall")


## Ikinci asama: hizlanir, kizarir, kayalari ucer ucer atar
func enrage() -> void:
	phase2 = true
	speed *= 1.5
	throw_t = 1.5
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.25, 0.05)
	l.light_energy = 4.0
	l.omni_range = 7.0
	l.position.y = 2.0
	add_child(l)
	var hot := VX.glow(Color(1.0, 0.25, 0.05), 0.35, 0.5)
	for mi in body.find_children("*", "MeshInstance3D", true, false):
		mi.material_overlay = hot
	main.boss_phase2(self)


## Uzaktaki oyuncuya kaya firlatir: kacarak vurmak bedava degil
func boss_throw(delta: float) -> void:
	throw_t -= delta
	if throw_t > 0.0 or global_position.distance_to(player.global_position) < 6.0 or player.dead:
		return
	throw_t = 2.2 if phase2 else 3.2
	var lead: Vector3 = player.velocity * 0.6
	lead.y = 0.0
	var from := global_position + Vector3.UP * 4.0
	main.throw_rock(from, player.global_position + lead, dmg_amount())
	if phase2:
		for s in [-1.0, 1.0]:
			main.throw_rock(from, player.global_position + lead + global_transform.basis.x * s * 5.0, dmg_amount())


func face_player() -> void:
	var tp: Vector3 = player.global_position
	tp.y = global_position.y
	if global_position.distance_squared_to(tp) > 0.01:
		look_at(tp, Vector3.UP, true)


func steer(want: Vector3) -> Vector3:
	if want == Vector3.ZERO:
		return want
	var space := get_world_3d().direct_space_state
	var o := global_position + Vector3.UP * (0.0 if fly else 0.7 * bs)
	for a in [0.0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8]:
		var dir := want.rotated(Vector3.UP, a)
		var q := PhysicsRayQueryParameters3D.create(o, o + dir * 2.4, 1)
		var hit := space.intersect_ray(q)
		if hit.is_empty() or (not fly and hit.normal.y > 0.6):
			return dir
	return want


func walk(delta: float) -> void:
	var target: Vector3 = player.global_position
	var sp := speed * (0.3 if slow_t > 0 else 1.0)
	var gap := Vector2(target.x - global_position.x, target.z - global_position.z).length()
	# oyuncu kosarken bulundugu yere degil, varacagi yere git: onunu keser
	var lead: Vector3 = player.velocity * clamp(gap / 14.0, 0.0, 1.0) * 0.9
	lead.y = 0.0
	# oyuncu yanindan gecip kactiysa arkasindan daha hizli kos
	if global_position.z > target.z + 2.0 and not boss:
		sp *= 1.15
	if slow_t > 0 and randf() < 0.05:
		main.burst(global_position + Vector3.UP * 0.2, [Color("9be86e")], 2)
	var to := chest() - center()
	if elite == "coban":
		tend(delta)
	if fly:
		var v := (target + lead + Vector3.UP * 2.3) - global_position
		var flat := Vector3(v.x, 0, v.z)
		if steer_t <= 0:
			steer_dir = steer(flat.normalized())
			steer_t = 0.15
		var hv := steer_dir * sp if flat.length() > 1.0 else Vector3.ZERO
		velocity = Vector3(hv.x, clamp(v.y * 2.0, -sp, sp), hv.z)
	else:
		var flat2 := Vector3(to.x + lead.x, 0, to.z + lead.z) if gap > 4.0 else Vector3(to.x, 0, to.z)
		if steer_t <= 0:
			steer_dir = steer(flat2.normalized())
			steer_t = 0.15
		var dir := steer_dir if flat2.length() > 1.1 else Vector3.ZERO
		if elite == "coban":
			# on safa girmez: yaklasinca geri cekilir, uzaktan izler
			dir = steer(-flat2.normalized()) if gap < 10.0 else (Vector3.ZERO if gap < 16.0 else steer_dir)
		if kind == "kartop":
			# yuvarlanan top hemen donemez: yana kacinca yanindan gecer
			velocity.x = lerp(velocity.x, dir.x * sp, clamp(delta * 2.2, 0.0, 1.0))
			velocity.z = lerp(velocity.z, dir.z * sp, clamp(delta * 2.2, 0.0, 1.0))
		else:
			velocity.x = dir.x * sp
			velocity.z = dir.z * sp
		if is_on_floor():
			velocity.y = -2.0
		else:
			velocity.y -= 20.0 * delta
		if is_on_wall() and is_on_floor() and randf() < 0.05:
			velocity.y = 5.0
	move_and_slide()
	face_player()
	if global_position.y < -30.0 or global_position.distance_to(target) > 85.0:
		main.despawn(self)
		return
	if attack_cd <= 0 and to.length() < d.range * (bs if boss else 1.0) and not player.dead:
		if not d.get("ranged", false) or has_sight():
			state = WINDUP
			t = 0.0
			Sfx.at("bip" if d.has("boom") else "hirla", global_position, 0.0 if d.has("boom") else -4.0, voice())


## Ses tonu: iri olan kalin, ufak olan ince
func voice() -> float:
	return {"zip": 1.5, "bot": 0.8, "viz": 2.0, "kaya": 0.55, "kiv": 1.25, "orm": 1.7, "bocek": 1.45, "penguen": 1.9, "kartop": 0.9, "buzcu": 1.6, "yeti": 0.6, "kopek": 1.1, "drone": 1.8, "patlak": 1.3, "dev": 0.5}[kind] * (0.7 if boss else (1.4 if small else 1.0))


func has_sight() -> bool:
	var q := PhysicsRayQueryParameters3D.create(center() + Vector3.UP * 0.5, chest(), 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func dmg_amount() -> int:
	return int(d.dmg * main.level_dmg() * (0.5 if small else (1.35 if boss else 1.0)))


func windup(delta: float, T: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 30.0 * delta)
	if not fly:
		velocity.y -= 20.0 * delta
	else:
		velocity.y = 0
	move_and_slide()
	face_player()
	var k: float = clamp(t / d.windup, 0.0, 1.0)
	body.position.x = sin(T * 70.0) * 0.03 * k
	body.scale = bs * Vector3(1.0 + 0.1 * k, 1.0 - 0.15 * k, 1.0 + 0.1 * k)
	if t < d.windup:
		return
	body.position.x = 0
	body.scale = Vector3.ONE * bs
	if d.get("boom", false):
		# kendini patlatir: oldurulmus sayilmaz
		dead = true
		remove_from_group("creatures")
		main.bot_blast(center(), dmg_amount())
		queue_free()
	elif d.get("ranged", false):
		var from: Vector3 = p.visor.global_position + (chest() - p.visor.global_position).normalized() * 0.3
		var aim: Vector3 = (chest() - from).normalized() + Vector3(randf_range(-0.03, 0.03), randf_range(-0.02, 0.02), randf_range(-0.03, 0.03))
		main.bolt(from, aim.normalized(), dmg_amount(), d.get("icy", false))
		attack_cd = d.cd
		state = WALK
		t = 0.0
	elif d.get("slam", false):
		main.shockwave(global_position, 3.4 * bs, dmg_amount())
		attack_cd = d.cd
		state = WALK
		t = 0.0
	else:
		var dir := (chest() - center()).normalized()
		velocity = dir * d.lspeed
		if not fly:
			velocity.y = max(velocity.y, d.jump)
		state = LUNGE
		t = 0.0
		hit_done = false


func lunge(delta: float) -> void:
	if not fly:
		velocity.y -= 20.0 * delta
	move_and_slide()
	# penguen gobeginin ustunde kayar
	body.rotation.x = 1.35 if kind == "penguen" else -0.4
	if kind == "penguen":
		body.rotation.z = 0.0
		body.position.y = 0.35
		if randf() < 0.4:
			main.burst(global_position + Vector3.UP * 0.15, [Color.WHITE, Color(0.75, 0.87, 1.0)], 5)
	if not hit_done and center().distance_to(chest()) < 1.6:
		hit_done = true
		player.damage(dmg_amount())
		main.burst(chest() + (center() - chest()).normalized() * 0.5, [d.c[0], Color(0.6, 0.0, 0.0)], 8)
	if t >= d.ltime:
		body.rotation.x = 0
		state = WALK
		t = 0.0
		attack_cd = d.cd
		velocity *= 0.3


func die(cause := "") -> void:
	if dead:
		return
	dead = true
	remove_from_group("creatures")
	var cols: Array = [d.c[0], d.c[1], Color.WHITE]
	if cause == "ice":
		cols = [Color(0.75, 0.95, 1), Color.WHITE]
	elif cause == "zap":
		cols = [Color(1, .95, .4), Color.WHITE, d.c[0]]
	main.burst(center(), cols, 22, cause == "zap" or cause == "ice")
	Sfx.at("olum", global_position, 0.0, clamp(voice(), 0.5, 1.6))
	if kind in ["zip", "kartop"] and not small and cause != "ice" and cause != "fall":
		for i in 2:
			main.pending_splits += 1
			var off := Vector3(randf_range(-0.8, 0.8), 0.2, randf_range(-0.8, 0.8))
			main.call_deferred("spawn_creature", kind, global_position + off, true)
	if d.has("boom") and cause != "fall" and cause != "ice":
		main.call_deferred("bot_blast", center(), 0)
	main.on_creature_died(self, cause)
	queue_free()


# ---------- Aletlere tepkiler ----------
func freeze(time: float, lethal: bool) -> void:
	if shield > 0.0:
		return
	state = FROZEN
	t = 0.0
	freeze_time = time
	freeze_lethal = lethal
	velocity = Vector3.ZERO
	body.rotation = Vector3.ZERO
	if ice == null:
		var r: float = d.r * bs * 2.0 + 0.4
		var h: float = d.h * bs + 0.4
		ice = VX.add(self, VX.boxmesh(Vector3(r, h, r)), VX.pbr(Color(0.65, 0.9, 1.0), 0.05, 0.1, 0.3, 0.55), Vector3(0, 0.0 if fly else h / 2.0 - 0.2, 0), Vector3(0, randf(), 0))


func unfreeze() -> void:
	if ice:
		ice.queue_free()
		ice = null
	state = WALK
	t = 0.0


func hit_blaster(dmg: float) -> void:
	take_damage(dmg, "hit")


## Patlama itmesi: kisa sure havaya savrulur, duvara carparsa ek hasar alir
func knock(v: Vector3, time: float, hits_wall: bool, fall := 0.0) -> void:
	if dead or shield > 0.0:
		return
	if ice:
		ice.queue_free()
		ice = null
	state = KNOCK
	t = 0.0
	velocity = v
	knock_time = time
	impact = hits_wall
	fall_dmg = fall
	body.scale = Vector3.ONE * bs
	body.position.x = 0