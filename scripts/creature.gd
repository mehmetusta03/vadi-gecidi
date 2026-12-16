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
	bs = 0.6 if small else (1.9 if boss else 1.0)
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
	max_hp = d.hp * (0.4 if small else (4.4 if boss else 1.0)) * main.hp_mult
	hp = max_hp
	build_bar()
	if fly:
		position.y += 2.0
	if skip_rise:
		state = WALK
	else:
		body.position.y = -2.2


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
	if state == FROZEN:
		n *= 1.5
	hp -= n
	bar.visible = true
	bar_t = 4.0
	var k: float = clamp(hp / max_hp, 0.0, 1.0)
	bar_fill.scale.x = max(k, 0.001)
	bar_fill.position.x = -0.43 * (1.0 - k)
	if show_num:
		main.on_hit(hp <= 0)
		main.damage_number(center() + Vector3.UP * (0.4 + d.h * 0.3), n, cause, get_instance_id())
		if state == WALK and not fly:
			velocity *= 0.4
	if hp <= 0:
		die(cause)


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
			q.size = Vector2(0.4, 0.4)
			var fm := VX.glow(Color(1.0, 0.45, 0.1), 1.5).duplicate()
			fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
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
	var fall_y: float = MapB.ph(global_position.z) - 7.0
	if global_position.y < fall_y and absf(global_position.z - MapB.RAVINE_Z) < 9.0:
		die("fall")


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
	if slow_t > 0 and randf() < 0.05:
		main.burst(global_position + Vector3.UP * 0.2, [Color("9be86e")], 2)
	var to := chest() - center()
	if fly:
		var v := (target + Vector3.UP * 2.3) - global_position
		var flat := Vector3(v.x, 0, v.z)
		if steer_t <= 0:
			steer_dir = steer(flat.normalized())
			steer_t = 0.15
		var hv := steer_dir * sp if flat.length() > 1.0 else Vector3.ZERO
		velocity = Vector3(hv.x, clamp(v.y * 2.0, -sp, sp), hv.z)
	else:
		var flat2 := Vector3(to.x, 0, to.z)
		if steer_t <= 0:
			steer_dir = steer(flat2.normalized())
			steer_t = 0.15
		var dir := steer_dir if flat2.length() > 1.1 else Vector3.ZERO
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
			Sfx.at("hirla", global_position, -4.0, voice())


## Ses tonu: iri olan kalin, ufak olan ince
func voice() -> float:
	return {"zip": 1.5, "bot": 0.8, "viz": 2.0, "kaya": 0.55, "kiv": 1.25, "orm": 1.7}[kind] * (0.7 if boss else (1.4 if small else 1.0))


func has_sight() -> bool:
	var q := PhysicsRayQueryParameters3D.create(center() + Vector3.UP * 0.5, chest(), 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func dmg_amount() -> int:
	return int(d.dmg * (0.5 if small else (1.35 if boss else 1.0)))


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
	if d.get("ranged", false):
		var from: Vector3 = p.visor.global_position + (chest() - p.visor.global_position).normalized() * 0.3
		var aim: Vector3 = (chest() - from).normalized() + Vector3(randf_range(-0.03, 0.03), randf_range(-0.02, 0.02), randf_range(-0.03, 0.03))
		main.bolt(from, aim.normalized(), dmg_amount())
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
	body.rotation.x = -0.4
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
	if kind == "zip" and not small and cause != "ice":
		for i in 2:
			main.pending_splits += 1
			var off := Vector3(randf_range(-0.8, 0.8), 0.2, randf_range(-0.8, 0.8))
			main.call_deferred("spawn_creature", "zip", global_position + off, true)
	main.on_creature_died(self, cause)
	queue_free()


# ---------- Aletlere tepkiler ----------
func freeze(time: float, lethal: bool) -> void:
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
	if dead:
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