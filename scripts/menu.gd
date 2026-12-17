extends Node3D
## Ana menu sahnesi: aksam isiginda kamp, agaclarin arasindan bakan yaratiklar ve menu arayuzu.
## Tum haritayi kurmaz, bu yuzden hizli acilir.

const VX = preload("res://scripts/vx.gd")
const MapB = preload("res://scripts/map.gd")
const CreatureS = preload("res://scripts/creature.gd")
const MenuUI = preload("res://scripts/menu_ui.gd")

# creature.gd'nin "main" olarak bekledigi alanlar; burada yaratiklar sadece yerinde canlanir
var ai_paused := true
var hp_mult := 1.0

var cam: Camera3D
var fires := []
var time := 0.0


func _ready() -> void:
	MapB.set_level(1)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	build_light()
	build_scene()
	cam = Camera3D.new()
	cam.fov = 55
	add_child(cam)
	move_camera()
	cam.current = true
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(MenuUI.new())


func build_light() -> void:
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.09, 0.13, 0.27)
	sm.sky_horizon_color = Color(0.85, 0.46, 0.26)
	sm.ground_horizon_color = Color(0.45, 0.28, 0.2)
	sm.ground_bottom_color = Color(0.06, 0.07, 0.08)
	sm.sky_curve = 0.1
	var sky := Sky.new()
	sky.sky_material = sm
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.8
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.glow_intensity = 0.5
	e.fog_enabled = true
	e.fog_light_color = Color(0.55, 0.36, 0.28)
	e.fog_density = 0.011
	e.fog_sky_affect = 0.1
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-14, 150, 0)
	sun.light_color = Color(1.0, 0.62, 0.36)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)
	Game.register_world(e, sun)
	Sfx.quiet()
	Sfx.loop("muzik", -6.0)
	Sfx.loop("ruzgar", -18.0)


func build_scene() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	VX.add(self, pm, VX.tri(Color(0.3, 0.36, 0.2), 0.95, 0.15))
	# agaclar: kamera ile kamp arasindaki acikligi bos birak
	for v in 3:
		var xf := []
		for n in 90:
			var p := Vector3(rng.randf_range(-60, 60), -0.2, rng.randf_range(-75, 2))
			if Vector2(p.x - 2.0, p.z + 1.0).length() < 13.0:
				continue
			xf.append(Transform3D(MapB.rand_basis(rng, rng.randf_range(0.9, 1.6)), p))
		MapB.scatter(self, MapB.tree_mesh(v), xf, [], 300.0, true)
	var bushes := []
	for n in 60:
		var p := Vector3(rng.randf_range(-25, 25), 0, rng.randf_range(-22, 3))
		if Vector2(p.x - 2.0, p.z + 1.0).length() > 8.5:
			bushes.append(Transform3D(MapB.rand_basis(rng, rng.randf_range(0.5, 1.1)), p))
	MapB.scatter(self, MapB.bush_mesh(), bushes, [], 300.0, true)
	var rock_m := VX.tri(Color(0.5, 0.48, 0.45), 0.95, 0.25)
	# ufuktaki daglar
	for k in 9:
		VX.add(self, VX.rock_mesh(k % 4), rock_m, Vector3(-120 + k * 30, -4, -125 - (k % 3) * 15), Vector3(0, k, 0), Vector3(30, 34 + (k % 4) * 9, 24))
	for n in 14:
		var a := rng.randf() * TAU
		VX.add(self, VX.rock_mesh(n % 4), rock_m, Vector3(2 + cos(a) * rng.randf_range(7, 12), 0.1, -2 + sin(a) * rng.randf_range(7, 12)), Vector3(0, a, 0), Vector3.ONE * rng.randf_range(0.3, 0.9))
	var info := {"fires": [], "flicker": []}
	MapB.campfire(self, Vector3(1.6, 0, 0), info)
	fires = info.fires
	MapB.tent(self, Vector3(5.6, 0, -3.4), -0.7, Color(0.45, 0.5, 0.32))
	MapB.crate(self, Vector3(3.9, 0, 1.2), 0.8, 0.4)
	for c in [["kaya", -1.2, -6.5, 0.15], ["orm", 2.6, -5.2, -0.1], ["bot", 0.3, -4.2, 0.1], ["zip", 3.3, -1.9, -0.2], ["bocek", -2.9, -3.6, 0.35], ["viz", 2.0, -3.2, 0.0]]:
		var n = CreatureS.new()
		n.kind = c[0]
		n.main = self
		n.skip_rise = true
		n.position = Vector3(c[1], 0, c[2])
		n.rotation.y = c[3]
		add_child(n)


func move_camera() -> void:
	cam.position = Vector3(-0.6 + sin(time * 0.12) * 0.5, 1.7 + sin(time * 0.2) * 0.06, 7.6)
	cam.look_at(Vector3(-0.4, 1.75, -3))


func _process(delta: float) -> void:
	time += delta
	move_camera()
	for l in fires:
		l.light_energy = 2.6 + sin(time * 11.0) * 0.3 + randf() * 0.4
