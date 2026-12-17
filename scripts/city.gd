extends RefCounted
## 3. bolum: Terk Edilmis Sehir. Gece, yagmur, neon.
## Meydan -> Cadde -> Viyaduk -> Yikinti -> Cokuk yol -> Metro tuneli -> Barikat -> Otopark catisi (pist).
## Arazi yuksekligi map.gd icinde (H3), burada binalar ve esyalar kurulur.

const VX = preload("res://scripts/vx.gd")
const MapB = preload("res://scripts/map.gd")

const NEON := [
	["OTEL", Color(1.0, 0.2, 0.45)], ["KEBAP", Color(1.0, 0.55, 0.1)], ["SİNEMA", Color(0.3, 0.75, 1.0)],
	["ECZANE", Color(0.25, 1.0, 0.45)], ["DÖNER", Color(1.0, 0.3, 0.15)], ["KAHVE", Color(1.0, 0.8, 0.3)],
	["BERBER", Color(0.45, 0.5, 1.0)], ["OYUN", Color(0.9, 0.3, 1.0)], ["FIRIN", Color(1.0, 0.65, 0.25)],
	["PLAK", Color(0.2, 1.0, 0.9)],
]


static func build(root: Node3D) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3434
	var info := {"flicker": [], "fires": [], "shocks": [], "neon": []}
	MapB.build_terrain(root)
	build_blocks(root, rng)
	build_skyline(root, rng)
	build_neon(root, info, rng)
	build_lamps(root, info)
	build_viaduct(root)
	build_gap(root)
	build_metro(root, info)
	build_cars(root, rng)
	build_barriers(root)
	build_rubble(root, rng)
	build_square(root, info)
	build_shocks(root, info)
	MapB.campfire(root, MapB.ground(MapB.px(230.0) + 6.0, 231.0), info)
	MapB.sign_post(root, MapB.ground(MapB.px(216.0) + 5.0, 216.0), "TAHLİYE  450 m", 0.0)
	MapB.sign_post(root, MapB.ground(MapB.px(207.0) - 5.0, 207.0), "SU ÇARPAR!", 0.0)
	info["beacon"] = MapB.build_finish(root)
	info["start"] = MapB.ground(MapB.px(MapB.Z_START), MapB.Z_START) + Vector3.UP * 0.3
	info["finish"] = MapB.ground(MapB.px(MapB.Z_END), MapB.Z_END)
	info["checkpoints"] = [
		{"z": 82.0, "name": "Viyadük"},
		{"z": -12.0, "name": "Metro girişi"},
		{"z": -146.0, "name": "Barikat"},
	]
	info["pickups"] = []
	for pk in [[1, 176.0, 6.0], [4, 118.0, -8.0], [2, 66.0, 5.0], [3, 2.0, -6.0], [4, -66.0, -3.5], [5, -156.0, -9.0]]:
		info.pickups.append({"tool": pk[0], "pos": MapB.ground(MapB.px(pk[1]) + pk[2], pk[1])})
	for cp in info.checkpoints:
		cp["pos"] = MapB.ground(MapB.px(cp.z), cp.z) + Vector3.UP * 0.3
		cp["flag_pos"] = MapB.ground(MapB.px(cp.z) + 4.5, cp.z)
	return info


# ---------- Binalar ----------
static func tower_mesh() -> BoxMesh:
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/building.gdshader")
	m.set_shader_parameter("noise_tex", VX.noise_tex(0.03, 512, false, 7))
	bm.material = m
	return bm


## Yolun iki yanina bitisik binalar: oyuncuyu caddede tutan duvar da bunlar
static func build_blocks(root: Node3D, rng: RandomNumberGenerator) -> void:
	var xf := []
	var col := []
	for side in [-1.0, 1.0]:
		var z := 240.0
		while z > -187.0:
			var L := rng.randf_range(12.0, 19.0)
			var zc := z - L * 0.5
			var h := rng.randf_range(16.0, 46.0)
			var hw := front(zc)
			# uc noktalarda cadde genisse bina geri cekilir
			hw = max(hw, max(front(z), front(z - L)) - 5.0)
			var yaw := MapB.path_yaw(zc)
			var pos := Vector3(MapB.px(zc) + side * (hw + 8.0), MapB.street_y(zc) - 8.0 + (h + 8.0) * 0.5, zc)
			var size := Vector3(16.0, h + 8.0, L + 1.0)
			xf.append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(size), pos))
			col.append(Color(rng.randf(), rng.randf(), 0.0))
			MapB.body_box(root, size, pos, Vector3(0, yaw, 0))
			z -= L
	# baslangicin arkasini kapatan sira
	for k in 5:
		var size := Vector3(15.0, rng.randf_range(34.0, 60.0), 12.0)
		var pos := Vector3(MapB.px(244.0) + (k - 2) * 14.5, size.y * 0.5 - 8.0, 248.0)
		xf.append(Transform3D(Basis.from_scale(size), pos))
		col.append(Color(rng.randf(), rng.randf(), 0.0))
		MapB.body_box(root, size, pos)
	MapB.scatter(root, tower_mesh(), xf, col, 0.0, true)


static func front(z: float) -> float:
	return max(MapB.width(z) * 0.5, 14.0) + 1.0


## Uzaktaki siluet: carpismasi yok
static func build_skyline(root: Node3D, rng: RandomNumberGenerator) -> void:
	var xf := []
	var col := []
	for n in 240:
		var z := rng.randf_range(-430.0, 290.0)
		var pz: float = clamp(z, -224.0, 226.0)
		var d := rng.randf_range(44.0, 190.0)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		if z < -262.0:
			d = rng.randf_range(0.0, 190.0)
		elif z < -186.0:
			d = rng.randf_range(62.0, 190.0)
		var h := rng.randf_range(30.0, 75.0) + (rng.randf_range(0.0, 45.0) if rng.randf() < 0.2 else 0.0)
		var size := Vector3(rng.randf_range(13.0, 26.0), h + 48.0, rng.randf_range(13.0, 26.0))
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.15, 0.15)) * Basis.from_scale(size), Vector3(MapB.px(pz) + side * d, size.y * 0.5 - 48.0, z)))
		col.append(Color(rng.randf(), rng.randf(), 1.0))
	MapB.scatter(root, tower_mesh(), xf, col, 0.0, false)


# ---------- Isiklar ----------
static func lamp_light(root: Node3D, pos: Vector3, c: Color, energy: float, rad: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = energy
	l.omni_range = rad
	l.position = pos
	l.distance_fade_enabled = true
	l.distance_fade_begin = 70.0
	l.distance_fade_length = 20.0
	root.add_child(l)
	return l


static func halo(root: Node3D, pos: Vector3, c: Color, size: float) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = VX.soft_tex()
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.modulate = c
	s.pixel_size = size / max(1.0, float(s.texture.get_width()))
	s.position = pos
	root.add_child(s)
	return s


static func build_neon(root: Node3D, info: Dictionary, rng: RandomNumberGenerator) -> void:
	var dark := VX.pbr(Color(0.06, 0.06, 0.08), 0.5, 0.4)
	var i := 0
	var z := 214.0
	while z > -184.0:
		if z > -30.0 or z < -112.0:
			var d: Array = NEON[i % NEON.size()]
			var side := 1.0 if i % 2 == 0 else -1.0
			var text := ""
			for ch in d[0]:
				text += ch + "\n"
			text = text.strip_edges()
			var n: int = d[0].length()
			var h := n * 1.0 + 0.5
			var pos := Vector3(MapB.px(z) + side * (front(z) - 1.1), MapB.street_y(z) + 4.2 + h * 0.5, z)
			var s := Node3D.new()
			s.position = pos
			root.add_child(s)
			VX.add(s, VX.boxmesh(Vector3(1.5, h, 0.25)), dark)
			var em := VX.pbr(d[1], 0.4, 0.0, 3.0)
			for e in [-1.0, 1.0]:
				VX.add(s, VX.boxmesh(Vector3(0.07, h, 0.07)), em, Vector3(e * 0.75, 0, 0.14))
				VX.add(s, VX.boxmesh(Vector3(1.5, 0.07, 0.07)), em, Vector3(0, e * h * 0.5, 0.14))
			var l := Label3D.new()
			l.text = text
			l.font_size = 120
			l.pixel_size = 0.0075
			l.line_spacing = -34.0
			l.outline_size = 10
			l.outline_modulate = Color(d[1].r, d[1].g, d[1].b, 0.5)
			l.modulate = Color(d[1].r * 0.5 + 0.5, d[1].g * 0.5 + 0.5, d[1].b * 0.5 + 0.5)
			l.position.z = 0.16
			s.add_child(l)
			halo(s, Vector3(-side * 0.3, 0, 0.5), Color(d[1].r, d[1].g, d[1].b, 0.22), h * 1.9)
			var li := lamp_light(s, Vector3(-side * 2.0, -h * 0.4, 1.2), d[1], 3.2, 15.0)
			if i % 4 == 1:
				info.neon.append({"light": li, "label": l, "e": 3.2})
			i += 1
		z -= rng.randf_range(19.0, 25.0)


static func build_lamps(root: Node3D, info: Dictionary) -> void:
	var iron := VX.pbr(Color(0.16, 0.17, 0.19), 0.5, 0.6)
	var bulb := VX.pbr(Color(1.0, 0.82, 0.5), 0.3, 0.0, 5.0)
	var off := VX.pbr(Color(0.2, 0.2, 0.2), 0.4)
	var i := 0
	var z := 224.0
	while z > -184.0:
		if z > -22.0 or z < -114.0:
			var side := -1.0 if i % 2 == 0 else 1.0
			var p := MapB.ground(MapB.px(z) + side * 9.5, z)
			var n := Node3D.new()
			n.position = p
			root.add_child(n)
			var lit := i % 5 != 3
			VX.add(n, VX.cyl_m(0.07, 0.11, 6.4, 8), iron, Vector3(0, 3.2, 0), Vector3(0, 0, 0.0 if lit else side * 0.12))
			VX.add(n, VX.boxmesh(Vector3(2.0, 0.09, 0.09)), iron, Vector3(-side * 0.95, 6.35, 0))
			VX.add(n, VX.boxmesh(Vector3(0.7, 0.12, 0.3)), bulb if lit else off, Vector3(-side * 1.8, 6.28, 0))
			MapB.cyl_body(root, 0.14, 6.0, p)
			if lit:
				lamp_light(n, Vector3(-side * 1.8, 5.9, 0), Color(1.0, 0.78, 0.5), 3.4, 15.0)
				halo(n, Vector3(-side * 1.8, 6.2, 0), Color(1.0, 0.8, 0.5, 0.35), 2.6)
		i += 1
		z -= 23.0


# ---------- Viyaduk, cokuk, metro ----------
static func conc() -> StandardMaterial3D:
	return VX.tri(Color(0.36, 0.37, 0.4), 0.85, 0.25)


static func build_viaduct(root: Node3D) -> void:
	var z := 100.0
	var cx := MapB.px(z)
	var y := MapB.street_y(z)
	MapB.solid(root, Vector3(44.0, 1.4, 11.0), Vector3(cx, y + 8.6, z), conc())
	for e in [-1.0, 1.0]:
		VX.add(root, VX.boxmesh(Vector3(44.0, 0.9, 0.3)), conc(), Vector3(cx, y + 9.7, z + e * 5.3))
		VX.add(root, VX.cyl_m(1.0, 1.2, 8.2, 12), conc(), Vector3(cx + e * 11.0, y + 4.0, z))
		MapB.cyl_body(root, 1.2, 8.0, Vector3(cx + e * 11.0, y, z))
	# yol levhasi
	var green := VX.pbr(Color(0.02, 0.3, 0.16), 0.5, 0.0, 0.35)
	VX.add(root, VX.boxmesh(Vector3(9.0, 2.2, 0.12)), green, Vector3(cx, y + 8.6, z + 5.75))
	var l := Label3D.new()
	l.text = "ŞEHİR MERKEZİ\nHELİKOPTER  325 m"
	l.font_size = 90
	l.pixel_size = 0.0075
	l.position = Vector3(cx, y + 8.6, z + 5.84)
	root.add_child(l)
	# ucunda asili kalmis araba
	var c := VX.add(root, car_mesh(1), null, Vector3(cx + 6.0, y + 10.1, z + 5.2), Vector3(0.45, 0.2, 0))
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Cokmus yolun ustundeki celik levha
static func build_gap(root: Node3D) -> void:
	var z := MapB.RAVINE_Z
	var y := MapB.ph(z)
	var x := MapB.px(z)
	var steel := VX.tri(Color(0.4, 0.3, 0.24), 0.6, 0.6, 0.5)
	var yel := VX.pbr(Color(0.95, 0.75, 0.1), 0.6)
	MapB.solid(root, Vector3(4.4, 0.3, 15.0), Vector3(x, y - 0.13, z), steel)
	for e in [-1.0, 1.0]:
		VX.add(root, VX.boxmesh(Vector3(0.12, 0.03, 15.0)), yel, Vector3(x + e * 2.05, y + 0.03, z))
		MapB.solid(root, Vector3(0.9, 0.3, 15.0), Vector3(x + e * 11.0, y - 0.13, z), steel)
	for i in 26:
		var xx := x + randf_range(-40.0, 40.0)
		VX.add(root, VX.boxmesh(Vector3(2.2, 0.8, 1.5)), conc(), Vector3(xx, MapB.H(xx, z) + 0.4, z + randf_range(-1, 1)), Vector3(randf(), randf() * TAU, randf()))
	MapB.sign_post(root, MapB.ground(x + 4.5, z + 9.5), "ÇÖKÜK", 0.0)
	lamp_light(root, Vector3(x, y - 4.0, z), Color(1.0, 0.35, 0.1), 3.0, 14.0)


static func build_metro(root: Node3D, info: Dictionary) -> void:
	var tile := VX.tri(Color(0.5, 0.54, 0.56), 0.4, 0.5)
	var band := VX.pbr(Color(0.95, 0.45, 0.08), 0.5, 0.0, 0.5)
	var tube := VX.pbr(Color(0.75, 0.95, 1.0), 0.3, 0.0, 4.5)
	var z := -20.0
	var i := 0
	while z > -115.0:
		var y := MapB.ph(z)
		var t := MapB.street_y(z) - y
		var x := MapB.px(z)
		var yaw := MapB.path_yaw(z)
		if t > 0.15:
			# yan duvarlar: cadde kotunun 2.2 m ustune cikar, tepeden atlanmasin
			for side in [-1.0, 1.0]:
				var hw := MapB.width(z) * 0.5 + 0.35
				var slope := (MapB.width(z - 1.0) - MapB.width(z + 1.0)) * 0.25
				MapB.solid(root, Vector3(0.6, t + 3.2, 4.6), Vector3(x + side * hw, y + (t + 3.2) * 0.5 - 1.0, z), tile, Vector3(0, yaw - side * slope * -1.0, 0))
				if t > 5.0:
					VX.add(root, VX.boxmesh(Vector3(0.05, 0.28, 4.4)), band, Vector3(x + side * (hw - 0.33), y + 1.7, z), Vector3(0, yaw, 0))
		if t > 6.2:
			MapB.solid(root, Vector3(15.0, 1.2, 4.6), Vector3(x, y + 6.2, z), conc(), Vector3(0, yaw, 0))
			if i % 2 == 0:
				VX.add(root, VX.boxmesh(Vector3(0.2, 0.1, 2.6)), tube, Vector3(x - 1.5, y + 5.5, z), Vector3(0, yaw, 0))
				var l := lamp_light(root, Vector3(x - 1.5, y + 4.9, z), Color(0.7, 0.92, 1.0), 2.4, 12.0)
				if i % 6 == 2:
					info.neon.append({"light": l, "label": null, "e": 2.4})
		z -= 4.2
		i += 1
	# giris tabelasi
	var gz := -38.0
	var gy := MapB.street_y(gz)
	VX.add(root, VX.boxmesh(Vector3(6.0, 1.5, 0.3)), VX.pbr(Color(0.75, 0.05, 0.08), 0.4, 0.0, 0.9), Vector3(MapB.px(gz), gy + 1.6, gz - 2.0))
	var lab := Label3D.new()
	lab.text = "M  METRO"
	lab.font_size = 130
	lab.pixel_size = 0.0075
	lab.position = Vector3(MapB.px(gz), gy + 1.6, gz - 1.82)
	root.add_child(lab)
	lamp_light(root, Vector3(MapB.px(gz), gy + 0.5, gz), Color(1.0, 0.2, 0.2), 2.5, 12.0)
	# durmus tren
	for k in 2:
		train(root, -58.0 - k * 16.0)


static func train(root: Node3D, z: float) -> void:
	var n := Node3D.new()
	n.position = Vector3(MapB.px(z) + 4.95, MapB.ph(z), z)
	n.rotation.y = MapB.path_yaw(z)
	root.add_child(n)
	var steel := VX.pbr(Color(0.55, 0.58, 0.62), 0.35, 0.7)
	var red := VX.pbr(Color(0.75, 0.08, 0.1), 0.45)
	var win := VX.pbr(Color(0.75, 0.85, 0.6), 0.2, 0.0, 0.9)
	var dark := VX.pbr(Color(0.04, 0.05, 0.06), 0.3)
	VX.add(n, VX.boxmesh(Vector3(2.6, 2.9, 15.0)), steel, Vector3(0, 1.95, 0))
	VX.add(n, VX.boxmesh(Vector3(2.66, 0.35, 15.02)), red, Vector3(0, 1.0, 0))
	VX.add(n, VX.boxmesh(Vector3(2.2, 0.5, 14.0)), dark, Vector3(0, 0.3, 0))
	for k in 6:
		var m := win if k % 3 != 1 else dark
		VX.add(n, VX.boxmesh(Vector3(2.68, 0.95, 1.6)), m, Vector3(0, 2.3, -6.0 + k * 2.4))
	for e in [-1.0, 1.0]:
		VX.add(n, VX.boxmesh(Vector3(1.9, 1.0, 0.04)), dark, Vector3(0, 2.3, e * 7.5))
	MapB.body_box(n, Vector3(2.6, 3.4, 15.0), Vector3(0, 1.7, 0))


# ---------- Arabalar, engeller ----------
static var _cars := {}


static func car_mesh(i: int) -> ArrayMesh:
	i = i % 5
	if _cars.has(i):
		return _cars[i]
	var paint := VX.pbr([Color(0.5, 0.07, 0.06), Color(0.8, 0.6, 0.08), Color(0.12, 0.22, 0.4), Color(0.5, 0.52, 0.54), Color(0.09, 0.08, 0.08)][i], 0.35, 0.4)
	var glass := VX.pbr(Color(0.05, 0.07, 0.09), 0.1, 0.4)
	var rub := VX.pbr(Color(0.04, 0.04, 0.04), 0.9)
	var lampm := VX.pbr(Color(0.7, 0.1, 0.08), 0.3, 0.0, 0.8)
	var parts := [
		[VX.boxmesh(Vector3(1.85, 0.55, 4.3)), Transform3D(Basis(), Vector3(0, 0.62, 0)), paint],
		[VX.boxmesh(Vector3(1.6, 0.5, 2.2)), Transform3D(Basis(), Vector3(0, 1.12, -0.2)), glass],
		[VX.boxmesh(Vector3(1.5, 0.07, 1.9)), Transform3D(Basis(), Vector3(0, 1.4, -0.2)), paint],
		[VX.boxmesh(Vector3(1.9, 0.16, 0.12)), Transform3D(Basis(), Vector3(0, 0.42, 2.16)), rub],
		[VX.boxmesh(Vector3(1.9, 0.16, 0.12)), Transform3D(Basis(), Vector3(0, 0.42, -2.16)), rub],
	]
	for s in [-1.0, 1.0]:
		parts.append([VX.boxmesh(Vector3(0.35, 0.14, 0.05)), Transform3D(Basis(), Vector3(s * 0.65, 0.7, 2.16)), lampm])
		for z in [-1.35, 1.35]:
			parts.append([VX.cyl_m(0.34, 0.34, 0.24, 12), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(s * 0.86, 0.34, z)), rub])
	_cars[i] = VX.merge(parts)
	return _cars[i]


static func build_cars(root: Node3D, rng: RandomNumberGenerator) -> void:
	var lists := {}
	var z := 212.0
	while z > -180.0:
		z -= rng.randf_range(6.0, 11.0)
		var skip := absf(z - MapB.RAVINE_Z) < 11.0 or (z < -18.0 and z > -118.0) or absf(z + 150.0) < 16.0 or absf(z - 100.0) < 4.0
		for side in [-1.0, 1.0]:
			if skip or rng.randf() < 0.35:
				continue
			var off: float = side * rng.randf_range(4.8, 8.2)
			# silah kaideleri ve kontrol noktalari acik kalsin
			var p := MapB.ground(MapB.px(z) + off, z)
			if [176.0, 118.0, 82.0, 66.0, 2.0, -12.0].any(func(q): return absf(q - z) < 4.2):
				continue
			var yaw := MapB.path_yaw(z) + rng.randf_range(-0.5, 0.5)
			var n := MapB.normal_at(p.x, p.z)
			var b := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, yaw)
			var k := rng.randi() % 5
			if not lists.has(k):
				lists[k] = []
			lists[k].append(Transform3D(b, p))
			MapB.body_box(root, Vector3(1.85, 1.45, 4.3), p + n * 0.72, b.get_euler())
	for k in lists:
		MapB.scatter(root, car_mesh(k), lists[k], [], 140.0, true)


## Yolu kesen beton engel: ustunden atlanir
static func barrier(root: Node3D, z: float, off := 0.0, L := 8.0, twist := 0.0) -> void:
	var p := MapB.ground(MapB.px(z) + off, z) + Vector3.UP * 0.35
	var yaw := MapB.path_yaw(z) + twist
	MapB.solid(root, Vector3(L, 0.8, 0.55), p, conc(), Vector3(0, yaw, 0))
	for k in int(L / 1.6):
		VX.add(root, VX.boxmesh(Vector3(0.7, 0.2, 0.58)), VX.pbr(Color(0.9, 0.25, 0.08), 0.6, 0.0, 0.3), p + Basis(Vector3.UP, yaw) * Vector3(-L * 0.5 + 0.8 + k * 1.6, 0.15, 0), Vector3(0, yaw, 0))


static func build_barriers(root: Node3D) -> void:
	for s in [[190.0, 0.15], [160.0, -0.2], [134.0, 0.1], [44.0, -0.1], [-116.0, 0.15], [-176.0, 0.0]]:
		barrier(root, s[0], 0.0, 8.0, s[1])


static func build_rubble(root: Node3D, rng: RandomNumberGenerator) -> void:
	for n in 46:
		var z := rng.randf_range(48.0, 74.0)
		var off := rng.randf_range(4.0, 13.0) * (-1.0 if rng.randf() < 0.5 else 1.0)
		if absf(z - 66.0) < 3.0 and off > 0.0:
			continue
		var s := rng.randf_range(0.5, 1.5)
		MapB.solid(root, Vector3(1.6, 0.7, 1.1) * s, MapB.ground(MapB.px(z) + off, z) + Vector3.UP * 0.2 * s, conc(), Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4)))
	var bag := VX.pbr(Color(0.05, 0.05, 0.06), 0.35)
	for n in 60:
		var z := rng.randf_range(-182.0, 224.0)
		if z < -18.0 and z > -118.0 or absf(z - MapB.RAVINE_Z) < 9.0:
			continue
		var p := MapB.ground(MapB.px(z) + (12.4 if n % 2 == 0 else -12.4), z)
		VX.add(root, VX.sphere_m(0.45, 8, 5), bag, p + Vector3.UP * 0.25, Vector3(0, n, 0), Vector3(1, 0.8, 1.15))


static func build_square(root: Node3D, info: Dictionary) -> void:
	var c := MapB.ground(MapB.px(-150.0), -150.0)
	for s in [[-136.0, -9.0, 0.3], [-136.0, 9.0, -0.3], [-162.0, -11.0, -0.2], [-162.0, 11.0, 0.2]]:
		barrier(root, s[0], s[1], 7.0, s[2])
	MapB.tent(root, MapB.ground(c.x + 13.0, c.z + 3.0), 1.6, Color(0.3, 0.36, 0.26))
	MapB.tent(root, MapB.ground(c.x + 13.0, c.z - 5.0), 1.5, Color(0.3, 0.36, 0.26))
	MapB.campfire(root, MapB.ground(c.x - 4.0, c.z + 5.0), info)
	for p in [Vector3(7, 0, -9), Vector3(7.9, 0, -9.2), Vector3(-12, 0, 5), Vector3(-12.8, 0, 4.2)]:
		MapB.crate(root, MapB.ground(c.x + p.x, c.z + p.z), 0.9, p.x)
	MapB.sign_post(root, MapB.ground(MapB.px(-130.0) + 4.5, -130.0), "BARİKAT", 0.0)


# ---------- Elektrikli su ----------
## Kopmus kablonun carptigi birikintiler. Zamanlama shocks.gd icinde
static func build_shocks(root: Node3D, info: Dictionary) -> void:
	var cable := VX.pbr(Color(0.03, 0.03, 0.03), 0.6)
	var i := 0
	for s in [[200.0, -1.8], [182.0, 1.9], [168.0, -1.4], [150.0, 2.0], [126.0, -1.7], [112.0, 1.6], [90.0, -1.8], [36.0, 1.7],
			[4.0, 1.8], [-58.0, -1.2], [-80.0, -2.6], [-122.0, 1.6], [-142.0, -2.4], [-158.0, 2.2]]:
		var p := MapB.ground(MapB.px(s[0]) + s[1], s[0])
		var r := 2.3 + (i % 3) * 0.25
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/puddle.gdshader")
		m.set_shader_parameter("noise_tex", VX.noise_tex(0.03, 512, false, 7))
		m.set_shader_parameter("offset", i * 0.37)
		var pm := PlaneMesh.new()
		pm.size = Vector2.ONE * r * 2.3
		var disc := VX.add(root, pm, m, p + Vector3.UP * 0.05)
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# yukaridan sarkan kablo
		VX.add(root, VX.cyl_m(0.03, 0.03, 5.6, 5), cable, p + Vector3(r * 0.55, 2.8, 0), Vector3(0, 0, -0.07))
		var l := lamp_light(root, p + Vector3.UP * 1.1, Color(0.45, 0.75, 1.0), 0.0, 10.0)
		info.shocks.append({"pos": p, "r": r, "mat": m, "light": l, "t": i * 1.3})
		i += 1
