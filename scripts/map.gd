extends RefCounted
## "Vadi Gecidi" haritasi: guneyden (kamp) kuzeye (tahliye noktasi) uzanan ~450 m'lik acik dogal parkur.
## Bolumler: Kamp -> Orman -> Nehir ve kopru -> Kanyon -> Karakol -> Tepe ve helikopter pisti.

const VX = preload("res://scripts/vx.gd")

const Z_START := 226.0
const Z_END := -224.0
static var RIVER_Z := 60.0
static var CREEK_Z := -15.0
static var RAVINE_Z := -186.0
## 1: Vadi Gecidi, 2: Karli Dag, 3: Terk Edilmis Sehir (city.gd). Butun arazi fonksiyonlari buna gore calisir
static var level := 1
const NOWHERE := 9999.0
const LAKE_Z := 121.0
const BR_A := 145.0
const BR_B := 70.0
const X_MIN := -200.0
const X_MAX := 200.0
const Z_MIN := -262.0
const Z_MAX := 262.0
const STEP := 2.0

static var nz1: FastNoiseLite
static var nz2: FastNoiseLite
static var nz3: FastNoiseLite


static func set_level(n: int) -> void:
	level = n
	RIVER_Z = 60.0 if n == 1 else NOWHERE
	CREEK_Z = -15.0 if n == 1 else NOWHERE
	RAVINE_Z = -186.0 if n == 1 else 18.0
	_clear = []


static func init_noise() -> void:
	if nz1 != null:
		return
	nz1 = FastNoiseLite.new()
	nz1.seed = 11
	nz1.frequency = 0.012
	nz2 = FastNoiseLite.new()
	nz2.seed = 22
	nz2.frequency = 0.06
	nz3 = FastNoiseLite.new()
	nz3.seed = 33
	nz3.frequency = 0.006


# ---------- Arazi fonksiyonlari ----------
## Ana yolun x konumu
static func px(z: float) -> float:
	if level == 2:
		return 30.0 * sin(z * 0.0155 + 0.6) + 8.0 * sin(z * 0.038 + 2.0)
	if level == 3:
		return 17.0 * sin(z * 0.0125 + 1.0)
	return 30.0 * sin(z * 0.011) + 12.0 * sin(z * 0.029 + 1.3)


## Sag catal yol (BR_B < z < BR_A arasinda ana yoldan ayrilir)
static func has_branch(z: float) -> bool:
	return level == 1 and z > BR_B and z < BR_A


static func pxb(z: float) -> float:
	if not has_branch(z):
		return px(z)
	return px(z) + 32.0 * sin(PI * (BR_A - z) / (BR_A - BR_B))


static func path_dist(x: float, z: float) -> float:
	var d := absf(x - px(z))
	if has_branch(z):
		d = min(d, absf(x - pxb(z)))
	return d


static func band(z: float, a: float, b: float, soft: float) -> float:
	return smoothstep(a - soft, a, z) * (1.0 - smoothstep(b, b + soft, z))


static func canyon(z: float) -> float:
	if level == 2:
		return band(z, -94.0, -40.0, 7.0)  # buz magarasi
	if level == 3:
		return band(z, -92.0, -42.0, 20.0)  # metro
	return band(z, -118.0, -58.0, 8.0)


static func width(z: float) -> float:
	if level == 3:
		var w3: float = lerp(30.0, 12.6, canyon(z))
		w3 = lerp(w3, 44.0, band(z, -163.0, -137.0, 6.0))
		w3 = lerp(w3, 42.0, band(z, 212.0, 250.0, 6.0))
		return lerp(w3, 46.0, band(z, -262.0, -204.0, 12.0))
	if level == 2:
		var w2 := 32.0
		w2 = lerp(w2, 92.0, lake(z))
		w2 = lerp(w2, 12.0, canyon(z))
		w2 = lerp(w2, 46.0, band(z, -165.0, -135.0, 10.0))
		w2 = lerp(w2, 50.0, band(z, 205.0, 250.0, 10.0))
		return lerp(w2, 46.0, band(z, -262.0, -208.0, 12.0))
	var w := 46.0
	w = lerp(w, 12.0, canyon(z))
	w = lerp(w, 56.0, band(z, -172.0, -128.0, 10.0))
	w = lerp(w, 56.0, band(z, 205.0, 250.0, 10.0))
	w = lerp(w, 50.0, band(z, -250.0, -205.0, 10.0))
	return w


## Basamak: a'dan b'ye inerken 0'dan 1'e
static func step_up(z: float, a: float, b: float) -> float:
	return smoothstep(0.0, 1.0, (a - z) / (a - b))


static func lake(z: float) -> float:
	return band(z, 100.0, 142.0, 6.0) if level == 2 else 0.0


## Kaygan buz uzerinde mi?
static func ice_at(x: float, z: float) -> bool:
	return level == 2 and lake(z) > 0.5 and absf(x - px(z)) < width(z) * 0.5 + 3.0


## Ucuruma ya da yariga dustu mu?
static func fell(pos: Vector3) -> bool:
	if level >= 2:
		return pos.y < ph(pos.z) - 8.0
	return absf(pos.z - RAVINE_Z) < 9.0 and pos.y < ph(pos.z) - 7.0


static func water_y(z: float) -> float:
	if absf(z - RIVER_Z) < 12.0:
		return river_y()
	if absf(z - CREEK_Z) < 5.0:
		return creek_y()
	return -1000.0


static func ph(z: float) -> float:
	if level == 2:
		# zirveye basamak basamak tirmanis; gol, yarik, kamp ve pist duz
		return 12.0 * step_up(z, 202.0, 152.0) + 14.0 * step_up(z, 90.0, 34.0) + 8.0 * step_up(z, 4.0, -34.0) \
			+ 4.0 * step_up(z, -36.0, -94.0) + 12.0 * step_up(z, -96.0, -134.0) + 12.0 * step_up(z, -167.0, -203.0)
	if level == 3:
		return street_y(z) - 6.6 * canyon(z)
	init_noise()
	return nz3.get_noise_1d(z) * 6.0 + (Z_START - z) * 0.03


static func H2(x: float, z: float) -> float:
	var d := absf(x - px(z))
	var w := width(z) * 0.5
	var cv := canyon(z)
	var lk := lake(z)
	var summit := step_up(z, -186.0, -212.0)
	var rise: float = lerp(38.0, 6.0, cv)
	var hill: float = lerp(30.0, 24.0, cv) + nz1.get_noise_2d(x, z) * 16.0
	# zirvede yamaclar yukselmez, ucuruma iner
	rise = lerp(rise, 24.0, summit)
	hill = lerp(hill, -46.0, summit)
	var h := ph(z) + smoothstep(w, w + rise, d) * hill
	h += (nz1.get_noise_2d(x * 2.0, z * 2.0) * 2.5 * smoothstep(5.0, 16.0, d) + nz2.get_noise_2d(x, z) * 0.9 * smoothstep(3.0, 10.0, d)) * (1.0 - lk) * (1.0 - cv * 0.7)
	h -= 0.5 * lk * (1.0 - smoothstep(w - 5.0, w + 2.0, d))
	h -= 16.0 * exp(-pow((z - RAVINE_Z) / 2.4, 2.0))
	h += smoothstep(178.0, 198.0, absf(x)) * 40.0 + smoothstep(240.0, 258.0, z) * 30.0
	h -= smoothstep(244.0, 262.0, -z) * 50.0
	return h


## Sehirde caddenin kotu: yikinti tepesi ve otopark rampasi (metro haric)
static func street_y(z: float) -> float:
	return 4.0 * band(z, 57.0, 63.0, 15.0) + 12.0 * step_up(z, -167.0, -203.0)


static func H3(x: float, z: float) -> float:
	var d := absf(x - px(z))
	var hw := width(z) * 0.5
	var h := ph(z)
	# metro duvarinin arkasi cadde kotuna cikar
	h += (street_y(z) - h) * smoothstep(hw + 2.5, hw + 4.5, d)
	h -= 16.0 * exp(-pow((z - RAVINE_Z) / 2.4, 2.0))
	# catinin kenari bosluk
	h -= 46.0 * step_up(z, -186.0, -212.0) * smoothstep(hw + 1.0, hw + 8.0, d)
	h -= smoothstep(244.0, 262.0, -z) * 60.0
	return h


static func H(x: float, z: float) -> float:
	init_noise()
	if level == 3:
		return H3(x, z)
	if level == 2:
		return H2(x, z)
	var d := path_dist(x, z)
	var w := width(z) * 0.5
	var cy := canyon(z)
	var rise: float = lerp(60.0, 7.0, cy)
	var hill_h: float = lerp(26.0, 34.0, cy) + nz1.get_noise_2d(x, z) * 14.0
	var h := ph(z) + smoothstep(w, w + rise, d) * hill_h
	# vadi icinde yumusak tepecikler
	h += nz1.get_noise_2d(x * 2.0, z * 2.0) * 2.5 * smoothstep(5.0, 16.0, d)
	h += nz2.get_noise_2d(x, z) * 1.1 * smoothstep(3.0, 10.0, d)
	# iki catal yolun arasindaki tepe
	if has_branch(z):
		var mid := (px(z) + pxb(z)) * 0.5
		var sep := absf(pxb(z) - px(z))
		h += 7.0 * exp(-pow((x - mid) / max(sep * 0.4, 1.0), 2.0)) * band(z, BR_B + 8.0, BR_A - 8.0, 8.0) * smoothstep(3.0, 7.0, d)
	h -= 3.6 * exp(-pow((z - RIVER_Z) / 5.0, 2.0))
	h -= 1.3 * exp(-pow((z - CREEK_Z) / 2.6, 2.0))
	h -= 16.0 * exp(-pow((z - RAVINE_Z) / 2.4, 2.0))
	h += smoothstep(178.0, 198.0, absf(x)) * 40.0 + smoothstep(240.0, 258.0, absf(z)) * 30.0
	return h


static func normal_at(x: float, z: float) -> Vector3:
	return Vector3(H(x - 1.0, z) - H(x + 1.0, z), 2.0, H(x, z - 1.0) - H(x, z + 1.0)).normalized()


static var _clear := []


static func clearings() -> Array:
	if not _clear.is_empty():
		return _clear
	_clear = [
		[Vector2(px(Z_START + 4.0), Z_START + 4.0), 15.0],
		[Vector2(px(-150.0), -150.0), 19.0],
		[Vector2(px(Z_END), Z_END), 13.0],
	]
	return _clear


static func path_mask(x: float, z: float) -> float:
	var m := 1.0 - smoothstep(2.2, 4.6, path_dist(x, z))
	for c in clearings():
		var dd: float = Vector2(x, z).distance_to(c[0])
		m = max(m, 1.0 - smoothstep(c[1] * 0.55, c[1], dd))
	return m


static func in_clearing(x: float, z: float, pad := 0.0) -> bool:
	for c in clearings():
		if Vector2(x, z).distance_to(c[0]) < c[1] + pad:
			return true
	return false


static func near_water(z: float, pad := 0.0) -> bool:
	return absf(z - RIVER_Z) < 9.0 + pad or absf(z - CREEK_Z) < 4.0 + pad or absf(z - RAVINE_Z) < 7.0 + pad


static func ground(x: float, z: float) -> Vector3:
	return Vector3(x, H(x, z), z)


static func path_yaw(z: float) -> float:
	return atan2(px(z - 0.5) - px(z + 0.5), -1.0)

# ---------- Yardimcilar ----------
static func body_box(parent: Node, size: Vector3, pos: Vector3, rot := Vector3.ZERO) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.rotation = rot
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	parent.add_child(sb)
	return sb


static func solid(parent: Node, size: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> StaticBody3D:
	var sb := body_box(parent, size, pos, rot)
	VX.add(sb, VX.boxmesh(size), m)
	return sb


static func cyl_body(parent: Node, r: float, h: float, pos: Vector3) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos + Vector3.UP * h / 2.0
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = r
	sh.height = h
	cs.shape = sh
	sb.add_child(cs)
	parent.add_child(sb)


static func sphere_body(parent: Node, r: float, pos: Vector3) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = r
	cs.shape = sh
	sb.add_child(cs)
	parent.add_child(sb)


static func scatter(parent: Node, mesh: Mesh, xforms: Array, colors: Array, vis_end: float, shadows: bool) -> void:
	if xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		if not colors.is_empty():
			mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.visibility_range_end = vis_end
	mmi.visibility_range_end_margin = 12.0
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)


static func chunk_add(chunks: Dictionary, z: float, xf: Transform3D, col = null) -> void:
	var k := int(floor(z / 40.0))
	if not chunks.has(k):
		chunks[k] = [[], []]
	chunks[k][0].append(xf)
	if col != null:
		chunks[k][1].append(col)


static func rand_basis(rng: RandomNumberGenerator, s: float) -> Basis:
	return Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s))


# ---------- Ana kurulum ----------
static func build(root: Node3D) -> Dictionary:
	init_noise()
	if level == 2:
		return build_mountain(root)
	if level == 3:
		return load("res://scripts/city.gd").build(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var info := {"flicker": [], "fires": []}

	build_terrain(root)
	build_water(root)
	build_grass(root, rng)
	build_trees(root, rng)
	build_rocks(root, rng)
	build_bridge(root)
	build_creek(root)
	build_ravine(root)
	build_logs(root)
	build_camp(root, info)
	build_canyon_props(root, rng)
	build_outpost(root, info)
	info["beacon"] = build_finish(root)

	info["start"] = ground(px(Z_START), Z_START) + Vector3.UP * 0.3
	info["finish"] = ground(px(Z_END), Z_END)
	info["checkpoints"] = [
		{"z": 44.0, "name": "Köprü"},
		{"z": -52.0, "name": "Kanyon girişi"},
		{"z": -146.0, "name": "Karakol"},
	]
	# yerden alinacak silahlar: [alet, z, yol(0 ana / 1 catal), yana kayma]
	info["pickups"] = []
	for pk in [[1, 172.0, 0, 6.0], [4, 108.0, 1, 0.0], [2, 34.0, 0, -6.0], [3, -44.0, 0, 5.0], [4, -100.0, 0, 3.0], [5, -158.0, 0, -8.0]]:
		var zz: float = pk[1]
		var xx: float = (pxb(zz) if pk[2] == 1 else px(zz)) + pk[3]
		info.pickups.append({"tool": pk[0], "pos": ground(xx, zz)})
	for cp in info.checkpoints:
		var x := px(cp.z) + 4.5
		cp["pos"] = ground(px(cp.z), cp.z) + Vector3.UP * 0.3
		cp["flag_pos"] = ground(x, cp.z)
	return info


# ---------- 2. bolum: Karli Dag ----------
static func build_mountain(root: Node3D) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9090
	var info := {"flicker": [], "fires": []}
	build_terrain(root)
	build_lake(root, rng)
	build_trees(root, rng)
	build_rocks(root, rng)
	build_ravine(root)
	build_logs(root)
	build_cave(root, rng)
	build_igloos(root, info)
	campfire(root, ground(px(Z_START + 4.0) + 5.0, Z_START + 6.0), info)
	sign_post(root, ground(px(Z_START - 6.0) + 5.0, Z_START - 6.0), "ZİRVE  450 m", 0.0)
	sign_post(root, ground(px(152.0) + 5.0, 152.0), "KAYGAN BUZ", 0.0)
	info["beacon"] = build_finish(root)
	info["start"] = ground(px(Z_START), Z_START) + Vector3.UP * 0.3
	info["finish"] = ground(px(Z_END), Z_END)
	info["checkpoints"] = [
		{"z": 84.0, "name": "Donmuş göl geçildi"},
		{"z": -26.0, "name": "Buz mağarası"},
		{"z": -146.0, "name": "İglo kampı"},
	]
	info["pickups"] = []
	for pk in [[1, 176.0, 6.0], [4, 122.0, 24.0], [2, 62.0, -5.0], [3, -8.0, 5.0], [4, -66.0, 2.5], [5, -156.0, -9.0]]:
		info.pickups.append({"tool": pk[0], "pos": ground(px(pk[1]) + pk[2], pk[1])})
	for cp in info.checkpoints:
		cp["pos"] = ground(px(cp.z), cp.z) + Vector3.UP * 0.3
		cp["flag_pos"] = ground(px(cp.z) + 4.5, cp.z)
	return info


static func build_lake(root: Node3D, rng: RandomNumberGenerator) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ice.gdshader")
	m.set_shader_parameter("noise_tex", VX.noise_tex(0.02, 512, false, 31))
	var pm := PlaneMesh.new()
	pm.size = Vector2(170, 62)
	VX.add(root, pm, m, Vector3(px(LAKE_Z), ph(LAKE_Z) - 0.46, LAKE_Z))
	# buza saplanmis kristal ve buz kutleleri: siper olur
	for n in 16:
		var z := rng.randf_range(102.0, 140.0)
		var x := px(z) + rng.randf_range(-34.0, 34.0)
		if absf(x - px(z)) > 4.0:
			crystal(root, Vector3(x, ph(LAKE_Z) - 0.5, z), rng.randf_range(1.0, 2.2), rng, false)


static func ice_mat() -> StandardMaterial3D:
	return VX.pbr(Color(0.5, 0.78, 0.95), 0.08, 0.1, 0.12, 0.82)


## Yerden cikan buz kristali demeti
static func crystal(root: Node3D, pos: Vector3, s: float, rng: RandomNumberGenerator, lit: bool) -> void:
	var m := VX.pbr(Color(0.35, 0.8, 1.0), 0.1, 0.0, 1.6, 0.9) if lit else ice_mat()
	for k in 5:
		var a := k * TAU / 5.0 + rng.randf()
		var h := s * rng.randf_range(0.8, 1.7) * (1.5 if k == 0 else 1.0)
		var tilt := 0.0 if k == 0 else rng.randf_range(0.25, 0.6)
		var off := Vector3(cos(a), 0, sin(a)) * (0.0 if k == 0 else 0.35 * s)
		VX.add(root, VX.cyl_m(0.0, 0.26, 1.0, 5), m, pos + off + Vector3.UP * h * 0.42, Vector3(sin(a) * tilt, a, -cos(a) * tilt), Vector3(s, h, s))
	cyl_body(root, 0.45 * s, 1.5 * s, pos)
	if lit:
		var l := OmniLight3D.new()
		l.light_color = Color(0.4, 0.8, 1.0)
		l.light_energy = 2.2
		l.omni_range = 11.0
		l.position = pos + Vector3.UP * 1.6 * s
		root.add_child(l)


## Buz magarasi: yolun ustunu kapatan buz kubbe, sarkitlar ve parlayan kristaller
static func build_cave(root: Node3D, rng: RandomNumberGenerator) -> void:
	var dark := VX.tri(Color(0.36, 0.5, 0.64), 0.35, 0.2)
	var z := -40.0
	var i := 0
	while z > -95.0:
		var x := px(z)
		var y := ph(z)
		var yaw := path_yaw(z)
		# kubbe: yan duvarlardan tepeye dizilen buz kutleleri
		for k in 7:
			var a := PI * (k + 0.5) / 7.0
			var off := Basis(Vector3.UP, yaw) * Vector3(cos(a) * 9.5, 0, 0)
			var r := rng.randf_range(2.9, 3.7)
			VX.add(root, VX.rock_mesh((i + k) % 4), dark, Vector3(x, y + 1.5 + sin(a) * 9.0, z) + off, Vector3(rng.randf(), rng.randf() * TAU, rng.randf()), Vector3(r, r * 1.2, r * 1.1))
		for k in 3:
			var h := rng.randf_range(1.2, 3.0)
			VX.add(root, VX.cyl_m(0.32, 0.0, 1.0, 6), ice_mat(), Vector3(x + rng.randf_range(-4.0, 4.0), y + 7.6 - h * 0.5, z + rng.randf_range(-1.5, 1.5)), Vector3.ZERO, Vector3(1, h, 1))
		if i % 3 == 0:
			var sd := 1.0 if i % 2 == 0 else -1.0
			crystal(root, ground(x + sd * 5.2, z), rng.randf_range(0.9, 1.3), rng, true)
		z -= 3.4
		i += 1
	sign_post(root, ground(px(-31.0) + 4.5, -31.0), "BUZ MAĞARASI", 0.0)


static func build_igloos(root: Node3D, info: Dictionary) -> void:
	var snow := VX.tri(Color(0.9, 0.94, 1.0), 0.8, 0.5)
	var hole := VX.pbr(Color(0.05, 0.07, 0.1), 0.9)
	var c := ground(px(-150.0), -150.0)
	for spec in [[-11.0, 4.0, 3.2], [12.0, -3.0, 2.8], [11.0, 9.0, 2.4]]:
		var p := ground(c.x + spec[0], c.z + spec[1])
		var r: float = spec[2]
		VX.add(root, VX.sphere_m(r, 14, 10), snow, p)
		sphere_body(root, r, p)
		var to := Vector3(c.x - p.x, 0, c.z - p.z).normalized()
		var yaw := atan2(to.x, to.z)
		VX.add(root, VX.cyl_m(r * 0.42, r * 0.42, r * 0.8, 12), snow, p + to * r + Vector3.UP * 0.1, Vector3(PI / 2, yaw, 0))
		VX.add(root, VX.cyl_m(r * 0.32, r * 0.32, r * 0.82, 12), hole, p + to * (r + 0.05) + Vector3.UP * 0.05, Vector3(PI / 2, yaw, 0))
	campfire(root, ground(c.x - 3.5, c.z + 5.0), info)
	for p in [Vector3(7, 0, -9), Vector3(7.9, 0, -9.2), Vector3(-8, 0, -7)]:
		crate(root, ground(c.x + p.x, c.z + p.z), 0.9, p.x)
	sign_post(root, ground(px(-132.0) + 4.5, -132.0), "İGLO KAMPI", 0.0)


# Arazi izgarasi: cim gibi cok sayida nesne yuksekligi buradan okur
static var grid_v: PackedVector3Array
static var grid_n: PackedVector3Array
static var grid_nx := 0


static func grid_normal(x: float, z: float) -> Vector3:
	return grid_n[int(round((z - Z_MIN) / STEP)) * grid_nx + int(round((x - X_MIN) / STEP))]


## Gorunen ucgenin tam ustundeki nokta
static func grid_ground(x: float, z: float) -> Vector3:
	var fx := (x - X_MIN) / STEP
	var fz := (z - Z_MIN) / STEP
	var i := int(fx)
	var j := int(fz)
	fx -= i
	fz -= j
	var k := j * grid_nx + i
	var b := grid_v[k + 1].y
	var c := grid_v[k + grid_nx].y
	var y: float
	if fx + fz <= 1.0:
		var a := grid_v[k].y
		y = a + (b - a) * fx + (c - a) * fz
	else:
		var d := grid_v[k + grid_nx + 1].y
		y = d + (c - d) * (1.0 - fx) + (b - d) * (1.0 - fz)
	return Vector3(x, y, z)


static func build_terrain(root: Node3D) -> void:
	var nx := int((X_MAX - X_MIN) / STEP) + 1
	var nzc := int((Z_MAX - Z_MIN) / STEP) + 1
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	verts.resize(nx * nzc)
	norms.resize(nx * nzc)
	cols.resize(nx * nzc)
	# sehir zemini icin: (yol ortasina uzaklik, z) ve yari genislik
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	uvs.resize(nx * nzc)
	uv2s.resize(nx * nzc)
	for j in nzc:
		var z := Z_MIN + j * STEP
		for i in nx:
			var x := X_MIN + i * STEP
			var k := j * nx + i
			verts[k] = Vector3(x, H(x, z), z)
			cols[k] = Color(path_mask(x, z), 0, 0)
			if level == 3:
				cols[k] = Color(cols[k].r, canyon(z), 1.0 if z < -200.0 else 0.0)
				uvs[k] = Vector2(x - px(z), z)
				uv2s[k] = Vector2(max(width(z) * 0.5, 14.0), 0)
	# normaller komsu noktalardan (yuksekligi bastan hesaplamadan)
	for j in nzc:
		for i in nx:
			var k := j * nx + i
			var l := verts[k - 1 if i > 0 else k]
			var r := verts[k + 1 if i < nx - 1 else k]
			var u := verts[k - nx if j > 0 else k]
			var d := verts[k + nx if j < nzc - 1 else k]
			norms[k] = (d - u).cross(r - l).normalized()
	grid_v = verts
	grid_n = norms
	grid_nx = nx
	var idx := PackedInt32Array()
	for j in nzc - 1:
		for i in nx - 1:
			var a := j * nx + i
			var b := a + 1
			var c := a + nx
			var d := c + 1
			idx.append_array([a, b, c, b, d, c])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	if level == 3:
		arr[Mesh.ARRAY_TEX_UV] = uvs
		arr[Mesh.ARRAY_TEX_UV2] = uv2s
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var sm := ShaderMaterial.new()
	sm.shader = load(["", "res://shaders/terrain.gdshader", "res://shaders/snow.gdshader", "res://shaders/asphalt.gdshader"][level])
	sm.set_shader_parameter("noise_tex", VX.noise_tex(0.03, 512, false, 7))
	am.surface_set_material(0, sm)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	root.add_child(mi)
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = am.create_trimesh_shape()
	sb.add_child(cs)
	root.add_child(sb)


static func build_water(root: Node3D) -> void:
	var wm := ShaderMaterial.new()
	wm.shader = load("res://shaders/water.gdshader")
	wm.set_shader_parameter("nmap", VX.noise_tex(0.04, 256, true, 9))
	var pm := PlaneMesh.new()
	pm.size = Vector2(220, 18)
	pm.subdivide_width = 60
	pm.subdivide_depth = 6
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = wm
	mi.position = Vector3(0, ph(RIVER_Z) - 1.4, RIVER_Z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


static func build_grass(root: Node3D, rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grng := RandomNumberGenerator.new()
	grng.seed = 7
	for b in 6:
		var a := grng.randf() * TAU
		var off := Vector3(grng.randf_range(-0.2, 0.2), 0, grng.randf_range(-0.2, 0.2))
		var h := grng.randf_range(0.35, 0.7)
		var side := Vector3(cos(a), 0, sin(a)) * 0.045
		var tip := Vector3(grng.randf_range(-0.1, 0.1), h, grng.randf_range(-0.1, 0.1))
		for v in [[off - side, Vector2(0, 0)], [off + side, Vector2(1, 0)], [off + tip, Vector2(0.5, 1)]]:
			st.set_normal(Vector3.UP)
			st.set_uv(v[1])
			st.add_vertex(v[0])
	var gm := st.commit()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/grass.gdshader")
	gm.surface_set_material(0, sm)
	var chunks := {}
	for n in 95000:
		var z := rng.randf_range(Z_END - 20.0, Z_START + 20.0)
		var w := width(z) * 0.5
		var x := px(z) + rng.randf_range(-w - 14.0, w + 14.0 + (32.0 if has_branch(z) else 0.0))
		var d := path_dist(x, z)
		if d < 3.4 or near_water(z, -2.5) or in_clearing(x, z, -4.0):
			continue
		if canyon(z) > 0.5 and rng.randf() < 0.75:
			continue
		var nrm := grid_normal(x, z)
		if nrm.y < 0.86:
			continue
		var s := rng.randf_range(0.8, 1.5)
		chunk_add(chunks, z, Transform3D(rand_basis(rng, s), grid_ground(x, z)), Color(rng.randf(), 0, 0))
	for k in chunks:
		scatter(root, gm, chunks[k][0], chunks[k][1], 75.0, false)


static func tree_mesh(v: int) -> ArrayMesh:
	var bark := VX.pbr(Color(0.3, 0.2, 0.13), 0.95)
	var needles := VX.pbr([Color(0.12, 0.24, 0.13), Color(0.15, 0.28, 0.12), Color(0.1, 0.2, 0.12)][v], 0.9)
	var parts := [[VX.cyl_m(0.16, 0.3, 4.0, 8), Transform3D(Basis(), Vector3(0, 2, 0)), bark]]
	var layers := [[2.3, 3.2, 3.0], [1.8, 2.6, 4.8], [1.3, 2.2, 6.4], [0.8, 1.6, 7.8]]
	for L in layers:
		parts.append([VX.cyl_m(0.0, L[0], L[1], 9), Transform3D(Basis(Vector3.UP, L[2]), Vector3(0, L[2], 0)), needles])
		if level == 2:
			parts.append([VX.cyl_m(0.0, L[0] * 0.8, L[1] * 0.72, 9), Transform3D(Basis(Vector3.UP, L[2] + 0.3), Vector3(0, L[2] + L[1] * 0.19, 0)), VX.pbr(Color(0.86, 0.91, 0.98), 0.85)])
	return VX.merge(parts)


static func bush_mesh() -> ArrayMesh:
	var leaf := VX.pbr(Color(0.18, 0.3, 0.12), 0.9)
	return VX.merge([
		[VX.sphere_m(0.7, 8, 5), Transform3D(Basis().scaled(Vector3(1, 0.75, 1)), Vector3(0, 0.45, 0)), leaf],
		[VX.sphere_m(0.5, 8, 5), Transform3D(Basis(), Vector3(0.55, 0.35, 0.2)), leaf],
		[VX.sphere_m(0.45, 8, 5), Transform3D(Basis(), Vector3(-0.45, 0.3, -0.25)), leaf],
	])


static func build_trees(root: Node3D, rng: RandomNumberGenerator) -> void:
	var meshes := [tree_mesh(0), tree_mesh(1), tree_mesh(2)]
	var chunks := [{}, {}, {}]
	var bushes := {}
	var count := 0
	for n in 9000:
		if count > 1400:
			break
		var z := rng.randf_range(Z_END - 30.0, Z_START + 30.0)
		var w := width(z) * 0.5
		var x := px(z) + rng.randf_range(-w - 80.0, w + 80.0)
		var d := path_dist(x, z)
		var forest := band(z, 90.0, 205.0, 15.0) if level == 1 else band(z, 152.0, 208.0, 8.0)
		if lake(z) > 0.1 and d < w + 4.0:
			continue
		var dmin: float = lerp(14.0, 6.0, forest)
		if d < dmin or near_water(z, 1.0) or in_clearing(x, z, 3.0):
			continue
		if absf(x) > 180.0:
			continue
		if d < w and rng.randf() < 0.55 - forest * 0.45:
			continue
		if canyon(z) > 0.3:
			continue
		if rng.randf() > 0.3 + forest * 0.7:
			continue
		if normal_at(x, z).y < 0.75:
			continue
		var s := rng.randf_range(0.8, 1.5)
		var p := ground(x, z) - Vector3.UP * 0.2
		var v := rng.randi() % 3
		chunk_add(chunks[v], z, Transform3D(rand_basis(rng, s), p))
		cyl_body(root, 0.3 * s, 4.0 * s, p)
		count += 1
		if rng.randf() < 0.5:
			var bx := x + rng.randf_range(-3, 3)
			var bz := z + rng.randf_range(-3, 3)
			if path_dist(bx, bz) > 4.0:
				chunk_add(bushes, bz, Transform3D(rand_basis(rng, rng.randf_range(0.7, 1.4)), ground(bx, bz)))
	for v in 3:
		for k in chunks[v]:
			scatter(root, meshes[v], chunks[v][k][0], [], 170.0, true)
	var bm := bush_mesh()
	for k in bushes:
		scatter(root, bm, bushes[k][0], [], 90.0, true)


static func rock(root: Node3D, pos: Vector3, s: float, v: int, rot: float) -> void:
	var m := VX.tri(Color(0.5, 0.48, 0.45), 0.95, 0.25)
	VX.add(root, VX.rock_mesh(v), m, pos, Vector3(0, rot, 0), Vector3.ONE * s)
	sphere_body(root, s * 0.78, pos)
	if level == 2:
		VX.add(root, VX.rock_mesh(v), VX.pbr(Color(0.88, 0.93, 1.0), 0.85), pos + Vector3.UP * s * 0.2, Vector3(0, rot, 0), Vector3(0.93, 0.9, 0.93) * s)


static func build_rocks(root: Node3D, rng: RandomNumberGenerator) -> void:
	var placed := 0
	for n in 3000:
		if placed > 420:
			break
		var z := rng.randf_range(Z_END - 20.0, Z_START + 20.0)
		var w := width(z) * 0.5
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var x := px(z) + side * rng.randf_range(4.0, w + 45.0)
		if path_dist(x, z) < 4.5 or in_clearing(x, z, 2.0) or near_water(z, 0.0) or lake(z) > 0.1:
			continue
		var s := rng.randf_range(0.5, 2.4)
		if canyon(z) > 0.5:
			s *= 1.6
		rock(root, ground(x, z) + Vector3.UP * s * 0.2, s, rng.randi() % 4, rng.randf() * TAU)
		placed += 1
	# yol kenarinda siper olacak kayalar
	for z in range(int(Z_START) - 20, int(Z_END) + 20, -17):
		if near_water(z, 2.0) or in_clearing(px(z), z, 4.0) or lake(z) > 0.1 or (level == 2 and canyon(z) > 0.3):
			continue
		var x := px(z) + (5.5 if (z / 17) % 2 == 0 else -5.5) + rng.randf_range(-1, 1)
		var s := rng.randf_range(0.9, 1.5)
		rock(root, ground(x, z) + Vector3.UP * s * 0.25, s, rng.randi() % 4, rng.randf() * TAU)


## Basamak taslari olan sig dere
static func build_creek(root: Node3D) -> void:
	var wm := ShaderMaterial.new()
	wm.shader = load("res://shaders/water.gdshader")
	wm.set_shader_parameter("nmap", VX.noise_tex(0.04, 256, true, 9))
	var pm := PlaneMesh.new()
	pm.size = Vector2(380, 7)
	pm.subdivide_width = 80
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = wm
	mi.position = Vector3(0, creek_y(), CREEK_Z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var m := VX.tri(Color(0.45, 0.44, 0.42), 0.9, 0.3)
	var k := 0
	var z := CREEK_Z + 3.6
	while z > CREEK_Z - 3.8:
		var x := px(z) + (0.5 if k % 2 == 0 else -0.5)
		var p := Vector3(x, creek_y() + 0.05, z)
		VX.add(root, VX.rock_mesh(k % 4), m, p, Vector3(0, k, 0), Vector3(0.55, 0.35, 0.55))
		body_box(root, Vector3(0.8, 0.3, 0.8), p)
		z -= 1.15
		k += 1


static func creek_y() -> float:
	return ph(CREEK_Z) - 0.55


static func river_y() -> float:
	return ph(RIVER_Z) - 1.4


## Derin yarik ve ustundeki kutuk kopruler
static func build_ravine(root: Node3D) -> void:
	var bark := VX.tri(Color(0.36, 0.25, 0.16), 0.95, 0.8)
	var y := ph(RAVINE_Z) - 0.25
	var main_x := px(RAVINE_Z)
	for xx in [main_x - 1.6, main_x - 0.8, main_x, main_x + 0.8, main_x + 1.6, main_x + 19.0, main_x - 23.0]:
		var sb := StaticBody3D.new()
		sb.position = Vector3(xx, y, RAVINE_Z)
		sb.rotation = Vector3(PI / 2, 0, 0)
		sb.collision_layer = 1
		root.add_child(sb)
		VX.add(sb, VX.cyl_m(0.42, 0.48, 15.0, 10), bark)
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = 0.45
		sh.height = 15.0
		cs.shape = sh
		sb.add_child(cs)
	# yarik dibi koyu kayalar
	var dark := VX.tri(Color(0.25, 0.24, 0.23), 0.95, 0.3)
	for i in 30:
		var x := randf_range(-170.0, 170.0)
		VX.add(root, VX.rock_mesh(i % 4), dark, Vector3(x, H(x, RAVINE_Z) + 0.3, RAVINE_Z + randf_range(-1, 1)), Vector3(0, i, 0), Vector3.ONE * randf_range(0.8, 1.8))
	sign_post(root, ground(main_x + 4.0, RAVINE_Z + 9.0), "DİKKAT: YARIK", 0.0)


## Yolu kesen devrilmis agaclar (ustunden atla ya da etrafindan dolas)
static func build_logs(root: Node3D) -> void:
	var bark := VX.tri(Color(0.33, 0.23, 0.15), 0.95, 0.8)
	var specs := [[188.0, 0], [118.0, 0], [98.0, 1], [8.0, 0], [-32.0, 0], [-126.0, 0], [-204.0, 0]]
	if level == 2:
		specs = [[190.0, 0], [164.0, 0], [72.0, 0], [44.0, 0], [-14.0, 0], [-112.0, 0], [-184.0, 0]]
	for spec in specs:
		var z: float = spec[0]
		var x: float = pxb(z) if spec[1] == 1 else px(z)
		var sb := StaticBody3D.new()
		sb.position = ground(x, z) + Vector3.UP * 0.35
		sb.rotation = Vector3(0, path_yaw(z) + randf_range(-0.25, 0.25), PI / 2)
		sb.collision_layer = 1
		root.add_child(sb)
		VX.add(sb, VX.cyl_m(0.38, 0.45, 8.0, 10), bark)
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = 0.42
		sh.height = 8.0
		cs.shape = sh
		sb.add_child(cs)
		for e in [-1.0, 1.0]:
			VX.add(sb, VX.cyl_m(0.36, 0.36, 0.05, 10), VX.pbr(Color(0.62, 0.48, 0.3), 0.9), Vector3(0, e * 4.0, 0))
	if level == 2:
		return
	# catal yol tabelasi
	sign_post(root, ground(px(BR_A - 2.0) + 3.5, BR_A - 2.0), "SOL: KISA YOL  |  SAĞ: TEPE YOLU", 0.0)


static func build_bridge(root: Node3D) -> void:
	var wood := VX.tri(Color(0.42, 0.29, 0.18), 0.85, 0.6)
	var dark := VX.pbr(Color(0.25, 0.17, 0.1), 0.9)
	var rope := VX.pbr(Color(0.6, 0.5, 0.35), 0.9)
	var z0 := RIVER_Z + 11.0
	var z1 := RIVER_Z - 11.0
	var y0 := H(px(z0), z0)
	var y1 := H(px(z1), z1)
	var z := z0
	while z >= z1:
		var t := (z0 - z) / (z0 - z1)
		var y: float = lerp(y0, y1, t) + sin(t * PI) * 0.6 + 0.05
		var x := px(z)
		var yaw := atan2(px(z - 0.5) - px(z + 0.5), -1.0) + PI
		solid(root, Vector3(3.6, 0.14, 0.9), Vector3(x, y, z), wood, Vector3(0, yaw, 0))
		if int(round((z0 - z) / 0.95)) % 4 == 0:
			for s in [-1.0, 1.0]:
				var pp := Vector3(x + s * 1.9, y - 1.4, z)
				VX.add(root, VX.cyl_m(0.11, 0.13, 3.6, 8), dark, pp)
		z -= 0.95
	# halat korkuluklar (sadece gorsel)
	for s in [-1.0, 1.0]:
		var prev := Vector3.ZERO
		var zz := z0
		while zz >= z1:
			var t := (z0 - zz) / (z0 - z1)
			var p := Vector3(px(zz) + s * 1.9, lerp(y0, y1, t) + sin(t * PI) * 0.6 + 1.0, zz)
			if prev != Vector3.ZERO:
				var mid := (prev + p) / 2.0
				var mi := VX.add(root, VX.cyl_m(0.025, 0.025, prev.distance_to(p), 5), rope, mid)
				mi.basis = Basis(Quaternion(Vector3.UP, (p - prev).normalized()))
			prev = p
			zz -= 1.9
		# korkuluk duvari (dusmeyi engelleyen gorunmez carpisma)
		for k in 5:
			var za: float = lerp(z0, z1, (k + 0.5) / 5.0)
			var t2 := (z0 - za) / (z0 - z1)
			body_box(root, Vector3(0.2, 1.2, 4.6), Vector3(px(za) + s * 1.9, lerp(y0, y1, t2) + sin(t2 * PI) * 0.6 + 0.6, za))


static var _crate_mat: StandardMaterial3D

static func crate_mat() -> StandardMaterial3D:
	if _crate_mat != null:
		return _crate_mat
	var t := VX.texf(32, func(x, y):
		var plank = (y / 8) % 2
		var base := Color(0.55, 0.38, 0.22) if plank == 0 else Color(0.5, 0.34, 0.2)
		if x < 3 or x > 28 or y < 3 or y > 28:
			base = Color(0.36, 0.24, 0.13)
		elif y % 8 == 0:
			base = Color(0.3, 0.2, 0.11)
		if (x == 4 or x == 27) and (y == 4 or y == 27):
			base = Color(0.6, 0.6, 0.6)
		var nn := sin(x * 1.7 + y * 0.3) * 0.03
		return Color(base.r + nn, base.g + nn, base.b + nn))
	var m := StandardMaterial3D.new()
	m.albedo_texture = t
	m.roughness = 0.85
	_crate_mat = m
	return m


static func crate(root: Node3D, pos: Vector3, s := 1.0, rot := 0.0) -> void:
	solid(root, Vector3.ONE * s, pos + Vector3.UP * s / 2.0, crate_mat(), Vector3(0, rot, 0))


static func tent(root: Node3D, pos: Vector3, rot: float, col: Color) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot
	root.add_child(n)
	var m := VX.pbr(col, 0.9)
	VX.add(n, VX.cyl_m(1.5, 1.5, 3.4, 3), m, Vector3(0, 0.75, 0), Vector3(0, 0, PI / 2), Vector3(1, 1, 1)).rotation = Vector3(PI / 2, 0, PI / 2)
	VX.add(n, VX.boxmesh(Vector3(0.6, 1.1, 0.05)), VX.pbr(Color(0.1, 0.1, 0.08), 0.9), Vector3(0, 0.55, 1.71))
	body_box(n, Vector3(2.4, 1.6, 3.4), Vector3(0, 0.8, 0))


static func campfire(root: Node3D, pos: Vector3, info: Dictionary) -> void:
	var wood := VX.pbr(Color(0.25, 0.16, 0.1), 0.95)
	for k in 5:
		VX.add(root, VX.cyl_m(0.08, 0.08, 1.0, 6), wood, pos + Vector3(0, 0.12, 0), Vector3(PI / 2 - 0.25, k * TAU / 5.0, 0))
	for k in 8:
		var a := k * TAU / 8.0
		VX.add(root, VX.rock_mesh(k % 4), VX.pbr(Color(0.35, 0.34, 0.33), 0.95), pos + Vector3(cos(a) * 0.65, 0.08, sin(a) * 0.65), Vector3.ZERO, Vector3.ONE * 0.18)
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.45, 0.45)
	var fm := VX.glow(Color(1.0, 0.5, 0.15), 1.2).duplicate()
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	fm.albedo_texture = VX.soft_tex()
	fm.vertex_color_use_as_albedo = true
	q.material = fm
	p.mesh = q
	p.amount = 40
	p.lifetime = 0.8
	p.direction = Vector3.UP
	p.spread = 15.0
	p.gravity = Vector3(0, 2.0, 0)
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.25
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 0.9, 0.4, 1))
	gr.set_color(1, Color(1, 0.2, 0.05, 0))
	p.color_ramp = gr
	p.position = pos + Vector3.UP * 0.3
	root.add_child(p)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.25)
	l.light_energy = 2.5
	l.omni_range = 9.0
	l.shadow_enabled = false
	l.position = pos + Vector3.UP * 0.9
	root.add_child(l)
	info.fires.append(l)


static func sign_post(root: Node3D, pos: Vector3, text: String, rot := 0.0) -> void:
	var wood := VX.pbr(Color(0.4, 0.28, 0.17), 0.9)
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot
	root.add_child(n)
	VX.add(n, VX.cyl_m(0.07, 0.08, 2.2, 6), wood, Vector3(0, 1.1, 0))
	VX.add(n, VX.boxmesh(Vector3(1.8, 0.5, 0.06)), wood, Vector3(0, 1.9, 0))
	var l := Label3D.new()
	l.text = text
	l.font_size = 48
	l.pixel_size = 0.006
	l.position = Vector3(0, 1.9, 0.04)
	l.modulate = Color(1, 0.95, 0.85)
	l.outline_size = 8
	n.add_child(l)


static func build_camp(root: Node3D, info: Dictionary) -> void:
	var c := ground(px(Z_START + 4.0), Z_START + 4.0)
	tent(root, c + Vector3(-6, 0, 4), 0.3, Color(0.45, 0.5, 0.32))
	tent(root, c + Vector3(6.5, 0, 5), -0.4, Color(0.55, 0.45, 0.3))
	tent(root, c + Vector3(-7, 0, -4), 1.2, Color(0.4, 0.45, 0.35))
	campfire(root, c + Vector3(0, H(c.x, c.z + 2) - c.y, 2), info)
	for p in [Vector3(4, 0, -2), Vector3(4.9, 0, -2.3), Vector3(-3, 0, 7), Vector3(9, 0, -3)]:
		var gp: Vector3 = ground(c.x + p.x, c.z + p.z)
		crate(root, gp, 0.9, p.x * 0.3)
	sign_post(root, ground(c.x + 7.5, c.z - 5), "TAHLİYE NOKTASI  450 m", -0.5)


static func build_canyon_props(root: Node3D, rng: RandomNumberGenerator) -> void:
	# kanyonun icine dusmus buyuk kayalar ve bir kaya kemer
	for z in [-66.0, -80.0, -93.0, -107.0]:
		var side := 1.0 if int(z) % 2 == 0 else -1.0
		var x := px(z) + side * rng.randf_range(2.5, 3.5)
		rock(root, ground(x, z) + Vector3.UP * 0.4, rng.randf_range(1.2, 1.7), rng.randi() % 4, rng.randf() * TAU)
	var az := -86.0
	var ax := px(az)
	var m := VX.tri(Color(0.48, 0.44, 0.4), 0.95, 0.25)
	for k in 9:
		var a := PI * k / 8.0
		var p := Vector3(ax + cos(a) * 7.0, H(ax, az) + sin(a) * 9.0, az)
		VX.add(root, VX.rock_mesh(k % 4), m, p, Vector3(0, k, 0), Vector3(2.2, 2.2, 2.2))
		if k == 0 or k == 8:
			sphere_body(root, 1.8, p)
	# kanyon sonu tabelasi
	sign_post(root, ground(px(-50.0) + 4.0, -50.0), "KANYON — DİKKAT", 0.0)


static func build_outpost(root: Node3D, info: Dictionary) -> void:
	var cz := -150.0
	var c := ground(px(cz), cz)
	var log_m := VX.pbr(Color(0.36, 0.25, 0.15), 0.95)
	var half := 14.0
	# cit duvarlari (kuzey ve guney kapili)
	var walls := [
		[Vector3(-half, 0, 0), Vector3(half, 0, 0), false],
		[Vector3(-half, 0, -half), Vector3(-half, 0, half), false],
		[Vector3(half, 0, -half), Vector3(half, 0, half), false],
		[Vector3(-half, 0, -half), Vector3(half, 0, -half), true],
		[Vector3(-half, 0, half), Vector3(half, 0, half), true],
	]
	var logs := []
	for wdef in walls.slice(1):
		var a: Vector3 = wdef[0]
		var b: Vector3 = wdef[1]
		var gate: bool = wdef[2]
		var L := a.distance_to(b)
		var n := int(L / 0.42)
		var gx := px(c.z + a.z) - c.x
		for i in n + 1:
			var p: Vector3 = a.lerp(b, float(i) / n)
			var is_gate := gate and absf(p.x - gx) < 3.5
			if not is_gate:
				var g := ground(c.x + p.x, c.z + p.z)
				var hgt := 3.0 + sin(i * 2.7) * 0.3
				logs.append(Transform3D(Basis(), g + Vector3(0, hgt / 2.0 - 0.3, 0)).scaled_local(Vector3(1, hgt / 3.0, 1)))
		# carpisma: kapinin iki yani ya da butun duvar
		if gate:
			for seg in [[-half, gx - 3.5], [gx + 3.5, half]]:
				var sl: float = seg[1] - seg[0]
				if sl > 0.2:
					var mx: float = (seg[0] + seg[1]) / 2.0
					body_box(root, Vector3(sl, 4, 0.5), ground(c.x + mx, c.z + a.z) + Vector3.UP * 1.5)
		else:
			var mid2 := (a + b) / 2.0
			body_box(root, Vector3(0.5, 4, L), ground(c.x + mid2.x, c.z + mid2.z) + Vector3.UP * 1.5)
	var lm := VX.merge([[VX.cyl_m(0.19, 0.21, 3.0, 7), Transform3D(), log_m], [VX.cyl_m(0.0, 0.19, 0.4, 7), Transform3D(Basis(), Vector3(0, 1.7, 0)), log_m]])
	scatter(root, lm, logs, [], 200.0, true)
	# gozetleme kulesi
	var tp := ground(c.x - 9, c.z + 8)
	for dx in [-1.2, 1.2]:
		for dz in [-1.2, 1.2]:
			VX.add(root, VX.cyl_m(0.12, 0.14, 6.0, 6), log_m, tp + Vector3(dx, 3.0, dz))
			cyl_body(root, 0.15, 6.0, tp + Vector3(dx, 0, dz))
	solid(root, Vector3(3.2, 0.2, 3.2), tp + Vector3(0, 5.5, 0), VX.tri(Color(0.42, 0.29, 0.18), 0.85, 0.6))
	VX.add(root, VX.cyl_m(0.0, 2.6, 1.4, 4), VX.pbr(Color(0.3, 0.22, 0.15), 0.9), tp + Vector3(0, 7.6, 0), Vector3(0, PI / 4, 0))
	for dx in [-1.2, 1.2]:
		for dz in [-1.2, 1.2]:
			VX.add(root, VX.cyl_m(0.06, 0.06, 1.6, 5), log_m, tp + Vector3(dx, 6.6, dz))
	var spot := SpotLight3D.new()
	spot.light_color = Color(1, 0.95, 0.8)
	spot.light_energy = 4.0
	spot.spot_range = 30.0
	spot.spot_angle = 30.0
	spot.position = tp + Vector3(0, 6.2, 0)
	root.add_child(spot)
	spot.look_at(c + Vector3(2, 0, -4))
	VX.add(root, VX.cyl_m(0.25, 0.18, 0.4, 10), VX.pbr(Color(1, 0.95, 0.8), 0.3, 0.0, 4.0), tp + Vector3(0, 6.2, 0))
	# kum torbalari, sandiklar, cadirlar, ates
	var bag := VX.pbr(Color(0.55, 0.5, 0.36), 0.95)
	for row in [[Vector3(5, 0, -6), 0.0], [Vector3(-5, 0, -6), 0.0], [Vector3(6, 0, 6), 1.2]]:
		var o: Vector3 = row[0]
		for k in 5:
			for lvl in 2:
				var bp := ground(c.x + o.x + (k - 2) * 0.75, c.z + o.z) + Vector3(0, 0.2 + lvl * 0.35, 0)
				VX.add(root, VX.capsule_m(0.2, 0.75), bag, bp + Vector3(0.35 * lvl, 0, 0), Vector3(0, 0, PI / 2))
		body_box(root, Vector3(3.8, 0.9, 0.5), ground(c.x + o.x, c.z + o.z) + Vector3.UP * 0.45)
	for p in [Vector3(9, 0, -9), Vector3(10, 0, -9), Vector3(9.5, 0.9, -9), Vector3(-10, 0, -2), Vector3(-10, 0, -3)]:
		var gp: Vector3 = ground(c.x + p.x, c.z + p.z) + Vector3.UP * p.y
		crate(root, gp, 0.9, 0.2)
	tent(root, ground(c.x + 8, c.z + 4), 1.6, Color(0.4, 0.45, 0.3))
	campfire(root, ground(c.x - 3, c.z + 4), info)
	sign_post(root, ground(c.x + 5, c.z + half + 3), "KARAKOL", 0.0)


static func build_finish(root: Node3D) -> Node3D:
	var c := ground(px(Z_END), Z_END)
	var n := Node3D.new()
	n.position = c
	root.add_child(n)
	var conc := VX.tri(Color(0.55, 0.55, 0.53), 0.9, 0.3)
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	n.add_child(sb)
	VX.add(sb, VX.cyl_m(7.0, 8.4, 0.6, 24), conc, Vector3(0, 0.1, 0))
	var cs := CollisionShape3D.new()
	# kenari rampa: basamak olunca yuruyerek cikilmiyordu
	var sh := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for k in 24:
		var a := k * TAU / 24.0
		pts.append(Vector3(cos(a) * 7.0, 0.3, sin(a) * 7.0))
		pts.append(Vector3(cos(a) * 8.4, -0.3, sin(a) * 8.4))
	sh.points = pts
	cs.shape = sh
	cs.position.y = 0.1
	sb.add_child(cs)
	var white := VX.pbr(Color(0.95, 0.95, 0.92), 0.6)
	VX.add(n, VX.boxmesh(Vector3(0.6, 0.02, 4.0)), white, Vector3(-1.2, 0.41, 0))
	VX.add(n, VX.boxmesh(Vector3(0.6, 0.02, 4.0)), white, Vector3(1.2, 0.41, 0))
	VX.add(n, VX.boxmesh(Vector3(1.8, 0.02, 0.6)), white, Vector3(0, 0.41, 0))
	VX.add(n, VX.torus_m(5.6, 6.0), VX.pbr(Color(0.95, 0.8, 0.1), 0.6), Vector3(0, 0.4, 0), Vector3.ZERO, Vector3(1, 0.02, 1))
	# isaret direkleri ve isik huzmesi
	for a in [0.8, 2.4, 3.9, 5.5]:
		var lp := Vector3(cos(a) * 7.4, 0, sin(a) * 7.4)
		VX.add(n, VX.cyl_m(0.08, 0.1, 1.2, 6), VX.pbr(Color(0.2, 0.2, 0.2), 0.5, 0.6), lp + Vector3(0, 0.6, 0))
		VX.add(n, VX.sphere_m(0.15), VX.pbr(Color(0.3, 1.0, 0.4), 0.3, 0.0, 5.0), lp + Vector3(0, 1.3, 0))
	var beam := VX.add(n, VX.cyl_m(0.8, 0.8, 80.0, 16), VX.glow(Color(0.3, 1.0, 0.45), 0.6, 0.35), Vector3(0, 40.0, 0))
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.name = "beam"
	var l := OmniLight3D.new()
	l.light_color = Color(0.3, 1.0, 0.45)
	l.light_energy = 3.0
	l.omni_range = 16.0
	l.position = Vector3(0, 3, 0)
	l.name = "light"
	n.add_child(l)
	sign_post(root, ground(c.x + 9, c.z + 10), "TAHLİYE", 0.0)
	return n
