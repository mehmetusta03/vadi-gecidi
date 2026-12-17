extends RefCounted
## Gorsel yardimcilar: PBR malzemeler, mesh onbellegi, kaya mesh'i, mesh birlestirme ve alet modelleri.

static var _mats := {}
static var _meshes := {}


# ---------- Malzemeler ----------
static func pbr(c: Color, rough := 0.8, metal := 0.0, emit := 0.0, alpha := 1.0) -> StandardMaterial3D:
	var key := "p|%s|%.2f|%.2f|%.2f|%.2f" % [c.to_html(false), rough, metal, emit, alpha]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c.r, c.g, c.b, alpha)
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	if alpha < 0.999:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats[key] = m
	return m


static func mat(c: Color, unshaded := false) -> StandardMaterial3D:
	if not unshaded:
		return pbr(c, 0.8, 0.0, 0.0, c.a)
	var key := "u|%s" % c.to_html(true)
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if c.a < 0.999:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[key] = m
	return m


## Isik saçan, toplamali (additive) efekt malzemesi
static func glow(c: Color, e := 2.0, alpha := 1.0) -> StandardMaterial3D:
	var key := "g|%s|%.2f|%.2f" % [c.to_html(false), e, alpha]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(c.r * e, c.g * e, c.b * e, alpha)
	_mats[key] = m
	return m


## Kenarlari yumusak yuvarlak leke: toz ve alev parcaciklari kare gorunmesin
static func soft_tex() -> GradientTexture2D:
	if not _meshes.has("soft"):
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.45, Color(1, 1, 1, 0.65))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.width = 64
		t.height = 64
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		_meshes["soft"] = t
	return _meshes["soft"]


static func noise_tex(freq := 0.05, size := 256, normal := false, seed := 1) -> NoiseTexture2D:
	var key := "n|%.3f|%d|%s|%d" % [freq, size, normal, seed]
	if _meshes.has(key):
		return _meshes[key]
	var nt := NoiseTexture2D.new()
	nt.width = size
	nt.height = size
	nt.seamless = true
	nt.as_normal_map = normal
	if normal:
		nt.bump_strength = 6.0
	var fn := FastNoiseLite.new()
	fn.frequency = freq
	fn.seed = seed
	fn.fractal_octaves = 4
	nt.noise = fn
	_meshes[key] = nt
	return nt


## Dokulu, uc duzlemli (triplanar) malzeme
static func tri(c: Color, rough := 0.9, scale := 0.25, metal := 0.0) -> StandardMaterial3D:
	var key := "t|%s|%.2f|%.2f|%.2f" % [c.to_html(false), rough, scale, metal]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.albedo_texture = noise_tex(0.08, 256, false, 3)
	m.normal_enabled = true
	m.normal_texture = noise_tex(0.08, 256, true, 3)
	m.normal_scale = 0.6
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(scale, scale, scale)
	m.roughness = rough
	m.metallic = metal
	_mats[key] = m
	return m


# ---------- Mesh'ler ----------
static func sphere_m(r: float, seg := 16, rings := 8) -> SphereMesh:
	var key := "s|%.3f|%d|%d" % [r, seg, rings]
	if not _meshes.has(key):
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * 2.0
		m.radial_segments = seg
		m.rings = rings
		_meshes[key] = m
	return _meshes[key]


static func cyl_m(top: float, bottom: float, h: float, seg := 12) -> CylinderMesh:
	var key := "c|%.3f|%.3f|%.3f|%d" % [top, bottom, h, seg]
	if not _meshes.has(key):
		var m := CylinderMesh.new()
		m.top_radius = top
		m.bottom_radius = bottom
		m.height = h
		m.radial_segments = seg
		m.rings = 1
		_meshes[key] = m
	return _meshes[key]


static func boxmesh(size: Vector3) -> BoxMesh:
	var key := "b|" + str(size)
	if not _meshes.has(key):
		var b := BoxMesh.new()
		b.size = size
		_meshes[key] = b
	return _meshes[key]


static func capsule_m(r: float, h: float) -> CapsuleMesh:
	var key := "k|%.3f|%.3f" % [r, h]
	if not _meshes.has(key):
		var m := CapsuleMesh.new()
		m.radius = r
		m.height = h
		m.radial_segments = 12
		m.rings = 4
		_meshes[key] = m
	return _meshes[key]


static func torus_m(inner: float, outer: float) -> TorusMesh:
	var key := "o|%.3f|%.3f" % [inner, outer]
	if not _meshes.has(key):
		var m := TorusMesh.new()
		m.inner_radius = inner
		m.outer_radius = outer
		m.rings = 16
		m.ring_segments = 8
		_meshes[key] = m
	return _meshes[key]


static func add(parent: Node, mesh: Mesh, m: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


static func mbox(parent: Node, size: Vector3, m: Material, pos: Vector3) -> MeshInstance3D:
	return add(parent, boxmesh(size), m, pos)


static func box(parent: Node, size: Vector3, c: Color, pos: Vector3, unshaded := false) -> MeshInstance3D:
	return add(parent, boxmesh(size), mat(c, unshaded), pos)


static func texf(n: int, f: Callable) -> ImageTexture:
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			img.set_pixel(x, y, f.call(x, y))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Gurultuyle bozulmus, koseli kaya mesh'i
static func rock_mesh(v: int) -> ArrayMesh:
	var key := "rock%d" % v
	if _meshes.has(key):
		return _meshes[key]
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 10
	sm.rings = 6
	var arr := sm.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var fn := FastNoiseLite.new()
	fn.seed = 100 + v
	fn.frequency = 0.8
	for i in verts.size():
		var p := verts[i]
		var k := 1.0 + fn.get_noise_3dv(p) * 0.45
		verts[i] = Vector3(p.x * k, p.y * k * 0.7, p.z * k)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = null
	arr[Mesh.ARRAY_TANGENT] = null
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var st := SurfaceTool.new()
	st.create_from(am, 0)
	st.deindex()
	st.generate_normals()
	st.index()  # birlestirirken indeksli aglarla karisinca kaybolmasin
	var out := st.commit()
	_meshes[key] = out
	return out


## parts: [[Mesh, Transform3D, Material], ...] -> malzeme basina bir yuzey
static func merge(parts: Array) -> ArrayMesh:
	var by_mat := {}
	for p in parts:
		if not by_mat.has(p[2]):
			by_mat[p[2]] = []
		by_mat[p[2]].append(p)
	var am := ArrayMesh.new()
	for m in by_mat:
		var st := SurfaceTool.new()
		for p in by_mat[m]:
			st.append_from(p[0], 0, p[1])
		st.commit(am)
		am.surface_set_material(am.get_surface_count() - 1, m)
	return am


# ---------- Alet modelleri (on taraf -Z, gercek boyut) ----------
static func tool_model(i: int) -> Node3D:
	var g := Node3D.new()
	var plastic := pbr(Color(0.72, 0.74, 0.77), 0.35)
	var dark := pbr(Color(0.08, 0.09, 0.1), 0.6)
	var metal := pbr(Color(0.7, 0.72, 0.75), 0.25, 0.9)
	var X90 := Vector3(-PI / 2, 0, 0)
	match i:
		0: # Dondurucu: beyaz govde, cam tank, parlayan bobinler
			add(g, capsule_m(0.05, 0.34), plastic, Vector3.ZERO, X90)
			add(g, boxmesh(Vector3(0.07, 0.05, 0.22)), dark, Vector3(0, -0.045, 0.02))
			add(g, cyl_m(0.022, 0.022, 0.2), metal, Vector3(0, 0, -0.25), X90)
			for z in [-0.2, -0.25, -0.3]:
				add(g, torus_m(0.026, 0.038), pbr(Color(0.3, 0.9, 1.0), 0.3, 0.0, 1.0), Vector3(0, 0, z), X90)
			add(g, cyl_m(0.036, 0.036, 0.14), pbr(Color(0.7, 0.95, 1.0), 0.05, 0.0, 0.0, 0.3), Vector3(0, 0.07, -0.02), X90)
			add(g, cyl_m(0.028, 0.028, 0.12), pbr(Color(0.2, 0.85, 1.0), 0.2, 0.0, 0.8), Vector3(0, 0.07, -0.02), X90)
			add(g, boxmesh(Vector3(0.035, 0.1, 0.045)), dark, Vector3(0, -0.085, 0.08), Vector3(0.3, 0, 0))
			add(g, sphere_m(0.02), pbr(Color(0.5, 0.95, 1.0), 0.2, 0.0, 1.5), Vector3(0, 0, -0.36))
		1: # Ruzgar topu: genis agizli namlu, donen pervane, basinc tanki
			var olive := pbr(Color(0.32, 0.38, 0.27), 0.45, 0.6)
			add(g, cyl_m(0.06, 0.06, 0.3), olive, Vector3.ZERO, X90)
			add(g, cyl_m(0.11, 0.065, 0.12), olive, Vector3(0, 0, -0.2), X90)
			add(g, cyl_m(0.098, 0.098, 0.01), dark, Vector3(0, 0, -0.255), X90)
			var fan := Node3D.new()
			fan.name = "fan"
			fan.position = Vector3(0, 0, -0.245)
			g.add_child(fan)
			for k in 4:
				add(fan, boxmesh(Vector3(0.17, 0.025, 0.006)), metal, Vector3.ZERO, Vector3(0, 0, k * PI / 4))
			add(g, sphere_m(0.055), pbr(Color(0.7, 0.12, 0.1), 0.35, 0.5), Vector3(0, -0.075, 0.05))
			add(g, cyl_m(0.022, 0.022, 0.012), pbr(Color(0.95, 0.95, 0.9), 0.4), Vector3(0.062, 0.02, 0.02), Vector3(0, 0, PI / 2))
			add(g, torus_m(0.06, 0.07), metal, Vector3(0, 0, 0.1), X90)
			add(g, boxmesh(Vector3(0.035, 0.1, 0.045)), dark, Vector3(0, -0.09, 0.12), Vector3(0.3, 0, 0))
		2: # Elektrik citi kurucu
			var yel := pbr(Color(0.95, 0.75, 0.1), 0.45, 0.1)
			add(g, boxmesh(Vector3(0.12, 0.08, 0.22)), yel, Vector3.ZERO)
			for z in [-0.06, 0.0, 0.06]:
				add(g, boxmesh(Vector3(0.122, 0.082, 0.02)), dark, Vector3(0, 0, z))
			for x in [-0.035, 0.035]:
				add(g, cyl_m(0.008, 0.008, 0.12), metal, Vector3(x, 0, -0.16), X90)
			add(g, boxmesh(Vector3(0.07, 0.004, 0.004)), glow(Color(1.0, 0.95, 0.5), 1.5), Vector3(0, 0, -0.21))
			add(g, boxmesh(Vector3(0.035, 0.1, 0.045)), dark, Vector3(0, -0.08, 0.06), Vector3(0.3, 0, 0))
		3: # Yapiskan bomba
			add(g, sphere_m(0.06), pbr(Color(0.45, 0.85, 0.3), 0.1, 0.0, 0.0, 0.75), Vector3(0, 0, -0.05))
			add(g, sphere_m(0.035), pbr(Color(0.5, 1.0, 0.3), 0.3, 0.0, 0.8), Vector3(0, 0, -0.05))
			add(g, torus_m(0.058, 0.068), metal, Vector3(0, 0, -0.05))
			add(g, cyl_m(0.025, 0.025, 0.03), metal, Vector3(0, 0.065, -0.05))
			add(g, sphere_m(0.012), pbr(Color(1, 0.15, 0.1), 0.3, 0.0, 2.5), Vector3(0, 0.085, -0.05))
		4: # Firlatma yayi kumandasi
			add(g, boxmesh(Vector3(0.07, 0.03, 0.13)), dark, Vector3.ZERO)
			add(g, boxmesh(Vector3(0.05, 0.003, 0.045)), pbr(Color(0.3, 1.0, 0.5), 0.3, 0.0, 2.0), Vector3(0, 0.016, -0.025))
			add(g, cyl_m(0.014, 0.014, 0.012), pbr(Color(0.9, 0.1, 0.1), 0.4, 0.0, 1.0), Vector3(0, 0.018, 0.035))
			add(g, cyl_m(0.003, 0.003, 0.12), metal, Vector3(0.025, 0.07, 0.04))
			add(g, sphere_m(0.008), pbr(Color(1, 0.2, 0.1), 0.3, 0.0, 5.0), Vector3(0.025, 0.13, 0.04))
		5: # Miknatis
			var red := pbr(Color(0.75, 0.08, 0.06), 0.35, 0.4)
			for x in [-0.06, 0.06]:
				add(g, cyl_m(0.028, 0.028, 0.2), red, Vector3(x, 0, -0.1), X90)
				add(g, cyl_m(0.029, 0.029, 0.04), metal, Vector3(x, 0, -0.22), X90)
			for k in 7:
				var a := PI * k / 6.0
				add(g, sphere_m(0.03), red, Vector3(cos(a) * 0.06, 0, sin(a) * 0.04 + 0.0))
			add(g, torus_m(0.03, 0.04), pbr(Color(0.3, 0.5, 1.0), 0.3, 0.0, 1.0), Vector3(0, 0, 0.04), X90)
			add(g, boxmesh(Vector3(0.035, 0.1, 0.045)), dark, Vector3(0, -0.07, 0.06), Vector3(0.3, 0, 0))
		6: # Sok tabancasi (baslangic silahi)
			var gun := pbr(Color(0.2, 0.21, 0.23), 0.4, 0.7)
			var orange := pbr(Color(1.0, 0.5, 0.12), 0.4, 0.0, 1.2)
			add(g, boxmesh(Vector3(0.06, 0.07, 0.26)), gun, Vector3(0, 0, -0.02))
			add(g, boxmesh(Vector3(0.065, 0.025, 0.2)), pbr(Color(0.35, 0.36, 0.38), 0.35, 0.8), Vector3(0, 0.045, -0.03))
			add(g, cyl_m(0.018, 0.022, 0.14), metal, Vector3(0, 0.01, -0.2), X90)
			add(g, torus_m(0.02, 0.03), orange, Vector3(0, 0.01, -0.24), X90)
			add(g, boxmesh(Vector3(0.062, 0.012, 0.16)), orange, Vector3(0, -0.01, -0.03))
			add(g, boxmesh(Vector3(0.04, 0.11, 0.05)), dark, Vector3(0, -0.08, 0.07), Vector3(0.25, 0, 0))
			add(g, cyl_m(0.022, 0.022, 0.06), pbr(Color(0.3, 0.6, 1.0), 0.2, 0.0, 0.6, 0.8), Vector3(0, 0.0, 0.08), X90)
	return g


## Silah modelleri (yuva sirasiyla). On taraf -Z, gercek boyut.
static func weapon_model(i: int) -> Node3D:
	if i == 0:
		return tool_model(6)
	var g := Node3D.new()
	var dark := pbr(Color(0.08, 0.09, 0.1), 0.6)
	var gun := pbr(Color(0.22, 0.23, 0.25), 0.4, 0.7)
	var metal := pbr(Color(0.62, 0.64, 0.67), 0.25, 0.9)
	var wood := pbr(Color(0.42, 0.26, 0.14), 0.7)
	var X90 := Vector3(-PI / 2, 0, 0)
	match i:
		1: # Pompali: cift namlu, ahsap kundak
			add(g, boxmesh(Vector3(0.07, 0.06, 0.2)), gun, Vector3(0, 0, 0.02))
			for x in [-0.018, 0.018]:
				add(g, cyl_m(0.017, 0.017, 0.42), metal, Vector3(x, 0.01, -0.27), X90)
			add(g, boxmesh(Vector3(0.06, 0.035, 0.18)), wood, Vector3(0, -0.03, -0.2))
			add(g, boxmesh(Vector3(0.05, 0.08, 0.16)), wood, Vector3(0, -0.04, 0.15), Vector3(0.25, 0, 0))
			add(g, boxmesh(Vector3(0.035, 0.1, 0.04)), dark, Vector3(0, -0.08, 0.05), Vector3(0.3, 0, 0))
		2: # Otomatik tufek: sarjor, durbun, uzun namlu
			add(g, boxmesh(Vector3(0.06, 0.08, 0.34)), gun, Vector3(0, 0, -0.04))
			add(g, cyl_m(0.014, 0.014, 0.26), metal, Vector3(0, 0.015, -0.33), X90)
			add(g, cyl_m(0.02, 0.02, 0.05), dark, Vector3(0, 0.015, -0.46), X90)
			add(g, boxmesh(Vector3(0.04, 0.12, 0.05)), dark, Vector3(0, -0.09, -0.06), Vector3(-0.2, 0, 0))
			add(g, cyl_m(0.02, 0.02, 0.13), dark, Vector3(0, 0.07, -0.03), X90)
			add(g, cyl_m(0.016, 0.016, 0.005), pbr(Color(0.3, 0.8, 1.0), 0.1, 0.0, 1.0), Vector3(0, 0.07, 0.035), X90)
			add(g, boxmesh(Vector3(0.05, 0.07, 0.14)), gun, Vector3(0, -0.01, 0.18))
			add(g, boxmesh(Vector3(0.035, 0.1, 0.04)), dark, Vector3(0, -0.09, 0.08), Vector3(0.3, 0, 0))
		3: # Bomba atar: tamburlu, kisa genis namlu
			add(g, cyl_m(0.075, 0.075, 0.12), gun, Vector3(0, -0.01, 0.0), X90)
			for k in 6:
				var a := k * TAU / 6.0
				add(g, cyl_m(0.02, 0.02, 0.125), pbr(Color(0.5, 0.45, 0.2), 0.4, 0.5), Vector3(cos(a) * 0.05, sin(a) * 0.05 - 0.01, 0.0), X90)
			add(g, cyl_m(0.04, 0.04, 0.3), pbr(Color(0.3, 0.36, 0.26), 0.45, 0.5), Vector3(0, 0.0, -0.2), X90)
			add(g, torus_m(0.038, 0.05), metal, Vector3(0, 0.0, -0.35), X90)
			add(g, boxmesh(Vector3(0.04, 0.1, 0.05)), dark, Vector3(0, -0.1, 0.07), Vector3(0.3, 0, 0))
			add(g, boxmesh(Vector3(0.05, 0.06, 0.16)), gun, Vector3(0, -0.02, 0.15))
		4: # Plazma topu
			var p := tool_model(0)
			for n in p.get_children():
				p.remove_child(n)
				g.add_child(n)
			p.free()
			add(g, sphere_m(0.035), pbr(Color(0.75, 0.4, 1.0), 0.2, 0.0, 2.0), Vector3(0, 0, -0.36))
		5: # Roketatar: omuz tupu
			var olive := pbr(Color(0.3, 0.34, 0.24), 0.6, 0.2)
			add(g, cyl_m(0.065, 0.065, 0.75), olive, Vector3(0, 0.06, -0.08), X90)
			add(g, cyl_m(0.075, 0.07, 0.08), dark, Vector3(0, 0.06, -0.47), X90)
			add(g, cyl_m(0.075, 0.06, 0.06), dark, Vector3(0, 0.06, 0.3), X90)
			add(g, sphere_m(0.05), pbr(Color(0.8, 0.2, 0.1), 0.4, 0.3), Vector3(0, 0.06, -0.46))
			add(g, boxmesh(Vector3(0.03, 0.06, 0.08)), dark, Vector3(-0.08, 0.1, -0.1))
			add(g, boxmesh(Vector3(0.035, 0.1, 0.04)), dark, Vector3(0, -0.04, 0.0), Vector3(0.3, 0, 0))
	return g


## Eldivenli kol (alet tutan el)
static func arm_model() -> Node3D:
	var g := Node3D.new()
	var sleeve := pbr(Color(0.22, 0.26, 0.2), 0.9)
	var glove := pbr(Color(0.12, 0.1, 0.08), 0.7)
	add(g, capsule_m(0.045, 0.36), sleeve, Vector3(0.02, -0.12, 0.22), Vector3(-1.2, 0.15, 0))
	add(g, boxmesh(Vector3(0.06, 0.055, 0.09)), glove, Vector3(0, -0.08, 0.08))
	add(g, boxmesh(Vector3(0.07, 0.03, 0.05)), pbr(Color(0.35, 0.3, 0.2), 0.8), Vector3(0.0, -0.05, 0.13))
	return g
