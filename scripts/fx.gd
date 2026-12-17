extends Node3D
## Efekt havuzu: isin, parcacik, toz ve hasar yazilari bir kez olusturulur, sonra tekrar kullanilir.
## (Her mermide dugum olusturup silmek kareleri takiltiyordu.)

const VX = preload("res://scripts/vx.gd")

const BEAMS := 24
const BURSTS := 32
const DUSTS := 8
const NUMBERS := 24
const NUMBER_LIFE := 0.8
const MERGE_TIME := 0.15  # bu sure icindeki vuruslar tek yazida toplanir

var beams := []
var bursts := []
var dusts := []
var numbers := []
var beam_i := 0
var burst_i := 0
var dust_i := 0
var number_i := 0
var mesh_lit: BoxMesh
var mesh_glow: BoxMesh
var ramps := {}
var fresh := []  # yeni baslayan toz: ilk karede rengi hazir olmadigi icin siyah gorunur, bir kare gizlenir


func _ready() -> void:
	mesh_lit = particle_mesh(0.1, false)
	mesh_glow = particle_mesh(0.08, true)
	for i in BEAMS:
		var n := Node3D.new()
		n.visible = false
		add_child(n)
		var core := VX.add(n, VX.cyl_m(0.025, 0.025, 1.0, 6), null, Vector3.ZERO, Vector3(PI / 2, 0, 0))
		var halo := VX.add(n, VX.cyl_m(0.07, 0.07, 1.0, 6), null, Vector3.ZERO, Vector3(PI / 2, 0, 0))
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beams.append({"node": n, "core": core, "halo": halo, "life": 0.0})
	for i in BURSTS:
		bursts.append(make_burst())
	for i in DUSTS:
		dusts.append(make_dust())
	for i in NUMBERS:
		var l := Label3D.new()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.font_size = 40
		l.outline_size = 10
		l.pixel_size = 0.006
		l.visible = false
		add_child(l)
		numbers.append({"label": l, "age": NUMBER_LIFE, "sum": 0.0, "id": 0})


func particle_mesh(s: float, unshaded: bool) -> BoxMesh:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.8
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var b := BoxMesh.new()
	b.size = Vector3.ONE * s
	b.material = m
	return b


func make_burst() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.9
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 6.0
	p.gravity = Vector3(0, -14, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.4
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


func make_dust() -> CPUParticles3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = VX.soft_tex()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var q := QuadMesh.new()
	q.size = Vector2(1.8, 1.8)
	q.material = m
	var gr := Gradient.new()
	gr.set_color(0, Color(0.5, 0.42, 0.32, 0.7))
	gr.set_color(1, Color(0.5, 0.42, 0.32, 0.0))
	var p := CPUParticles3D.new()
	p.emitting = false
	p.mesh = q
	p.one_shot = true
	p.explosiveness = 1.0  # daha dusuk olursa dogmayi bekleyen parcaciklar siyah leke gibi cizilir
	p.amount = 14
	p.lifetime = 1.4
	p.direction = Vector3.UP
	p.spread = 60.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 2.0
	p.gravity = Vector3(0, 0.3, 0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.6
	p.color_ramp = gr
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


func _process(delta: float) -> void:
	for i in range(fresh.size() - 1, -1, -1):
		fresh[i][1] -= 1
		if fresh[i][1] <= 0:
			fresh[i][0].visible = true
			fresh.remove_at(i)
	for b in beams:
		if b.life > 0.0:
			b.life -= delta
			if b.life <= 0.0:
				b.node.visible = false
	for n in numbers:
		if n.age < NUMBER_LIFE:
			n.age += delta
			var l: Label3D = n.label
			l.position.y += delta * 1.3
			var a: float = clamp((NUMBER_LIFE - n.age) / 0.5, 0.0, 1.0)
			l.modulate.a = a
			l.outline_modulate.a = a
			if n.age >= NUMBER_LIFE:
				l.visible = false


func beam(a: Vector3, b: Vector3, col: Color, life: float) -> void:
	var dist := a.distance_to(b)
	if dist < 0.05:
		return
	var e: Dictionary = beams[beam_i]
	beam_i = (beam_i + 1) % BEAMS
	var n: Node3D = e.node
	var up := Vector3.UP if absf((b - a).normalized().y) < 0.99 else Vector3.RIGHT
	n.scale = Vector3.ONE
	n.look_at_from_position((a + b) / 2.0, b, up)
	n.scale = Vector3(1, 1, dist)
	e.core.material_override = VX.glow(col, 3.0)
	e.halo.material_override = VX.glow(col, 0.8, 0.4)
	e.life = life
	n.visible = true


## Verilen renklerden rastgele secen gecis; her renk kumesi icin bir kez uretilir
func ramp(cols: Array) -> Gradient:
	if not ramps.has(cols):
		var g := Gradient.new()
		g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		var off := PackedFloat32Array()
		for i in cols.size():
			off.append(float(i) / cols.size())
		g.offsets = off
		g.colors = PackedColorArray(cols)
		ramps[cols.duplicate()] = g
	return ramps[cols]


func burst(pos: Vector3, cols: Array, n: int, glow: bool) -> void:
	var p: CPUParticles3D = bursts[burst_i]
	burst_i = (burst_i + 1) % BURSTS
	p.global_position = pos
	p.mesh = mesh_glow if glow else mesh_lit
	if p.amount != n:
		p.amount = n
	p.color_initial_ramp = ramp(cols)
	p.restart()
	p.emitting = true


func dust(pos: Vector3) -> void:
	var p: CPUParticles3D = dusts[dust_i]
	dust_i = (dust_i + 1) % DUSTS
	p.global_position = pos + Vector3.UP * 0.3
	p.visible = false
	fresh.append([p, 2])
	p.restart()
	p.emitting = true


func number(pos: Vector3, amount: float, col: Color, id: int) -> void:
	for n in numbers:
		if n.id == id and n.age < MERGE_TIME:
			n.sum += amount
			n.label.text = str(int(round(n.sum)))
			return
	var e: Dictionary = numbers[number_i]
	number_i = (number_i + 1) % NUMBERS
	e.id = id
	e.age = 0.0
	e.sum = amount
	var l: Label3D = e.label
	l.text = str(int(round(amount)))
	l.modulate = col
	l.outline_modulate = Color.BLACK
	l.global_position = pos + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
	l.visible = true
