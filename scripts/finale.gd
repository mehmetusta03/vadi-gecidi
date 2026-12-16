extends Node3D
## Final: pistte 60 saniye dayan. Kaya Kral'i yenersen helikopter hemen iner.

const VX = preload("res://scripts/vx.gd")
const MapB = preload("res://scripts/map.gd")
const HOLD := 60.0
const AREA := 22.0       # bu yaricapin disinda sayac durur
const BOSS_AT := 54.0
const LAND := 9.0        # son bu kadar saniyede helikopter iner

var main
var active := false
var left := HOLD
var boss
var boss_done := false
var spawn_t := 0.0
var heli: Node3D
var rotor: Node3D
var tail_rotor: Node3D


func _ready() -> void:
	build_heli()
	heli.visible = false


func build_heli() -> void:
	heli = Node3D.new()
	add_child(heli)
	var body := VX.pbr(Color(0.24, 0.3, 0.2), 0.5, 0.3)
	var dark := VX.pbr(Color(0.07, 0.08, 0.08), 0.5, 0.4)
	var glass := VX.pbr(Color(0.25, 0.4, 0.5), 0.08, 0.5)
	VX.add(heli, VX.sphere_m(1.5), body, Vector3.ZERO, Vector3.ZERO, Vector3(0.95, 0.95, 1.7))
	VX.add(heli, VX.sphere_m(1.2), glass, Vector3(0, 0.2, 1.35), Vector3.ZERO, Vector3(0.95, 0.85, 1.0))
	VX.add(heli, VX.cyl_m(0.16, 0.45, 5.0), body, Vector3(0, 0.35, -4.4), Vector3(-PI / 2, 0, 0))
	VX.add(heli, VX.boxmesh(Vector3(0.12, 1.5, 0.8)), body, Vector3(0, 1.0, -6.8), Vector3(-0.4, 0, 0))
	VX.add(heli, VX.boxmesh(Vector3(1.0, 0.5, 1.8)), dark, Vector3(0, 1.45, -0.3))
	VX.add(heli, VX.cyl_m(0.1, 0.1, 0.6), dark, Vector3(0, 1.95, -0.2))
	for s in [-1.0, 1.0]:
		VX.add(heli, VX.capsule_m(0.07, 4.4), dark, Vector3(s * 1.15, -1.75, 0.2), Vector3(PI / 2, 0, 0))
		for z in [-0.9, 1.1]:
			VX.add(heli, VX.cyl_m(0.05, 0.05, 0.9), dark, Vector3(s * 1.0, -1.35, z), Vector3(0, 0, s * 0.35))
	rotor = Node3D.new()
	rotor.position = Vector3(0, 2.25, -0.2)
	heli.add_child(rotor)
	for k in 4:
		VX.add(rotor, VX.boxmesh(Vector3(10.0, 0.04, 0.28)), dark, Vector3.ZERO, Vector3(0, k * PI / 4, 0))
	tail_rotor = Node3D.new()
	tail_rotor.position = Vector3(0.16, 1.4, -7.0)
	heli.add_child(tail_rotor)
	for k in 2:
		VX.add(tail_rotor, VX.boxmesh(Vector3(0.04, 1.7, 0.12)), dark, Vector3.ZERO, Vector3(k * PI / 2, 0, 0))
	var l := SpotLight3D.new()
	l.light_energy = 8.0
	l.spot_range = 45.0
	l.spot_angle = 28.0
	l.rotation.x = -PI / 2
	l.position.y = -1.2
	heli.add_child(l)


func start() -> void:
	active = true
	left = HOLD
	boss_done = false
	spawn_t = 1.0
	main.beacon.get_node("beam").visible = false
	main.hud.banner("PİSTİ SAVUN!", "Helikopter yolda. 60 saniye dayan.", Color("ffd23f"))
	main.hud.banner_fade(3.0)
	Sfx.play("gok", -2.0)


## Oyuncu finalde olurse: bastan
func reset() -> void:
	active = false
	boss = null
	heli.visible = false
	main.beacon.get_node("beam").visible = true
	Sfx.loop("heli", -60.0)


func boss_alive() -> bool:
	return boss != null and is_instance_valid(boss) and not boss.dead


func in_area() -> bool:
	var f: Vector3 = main.info.finish
	var p: Vector3 = main.player.global_position
	return Vector2(p.x - f.x, p.z - f.z).length() < AREA


func on_boss_dead() -> void:
	boss_done = true
	left = min(left, LAND)
	main.hud.banner("KAYA KRAL YENİLDİ!", "Helikopter iniyor!")
	main.hud.banner_fade(3.0)


func _process(delta: float) -> void:
	if not active or main.finished:
		if main.finished and heli.visible:
			spin(delta)
			heli.position.y += delta * 5.0
		return
	var f: Vector3 = main.info.finish
	if main.player.dead:
		return
	if in_area():
		left = max(0.0, left - delta)
	if left < BOSS_AT and boss == null and not boss_done:
		boss = main.spawn_boss()
	spawn_t -= delta
	if spawn_t <= 0.0 and left > 4.0:
		spawn_t = randf_range(2.0, 3.0)
		if main.alive_count() < (4 if boss_alive() else 6):
			main.spawn_ring(f)
	Sfx.loop("heli", lerp(-34.0, -3.0, 1.0 - left / HOLD))
	if left < LAND + 8.0:
		heli.visible = true
		spin(delta)
		var k: float = clamp(left / (LAND + 8.0), 0.0, 1.0)
		heli.position = f + Vector3(sin(k * 3.0) * 30.0 * k, 4.3 + 55.0 * k * k, -60.0 * k)
		heli.rotation = Vector3(0.25 * k, k * 1.2, 0)
	if left <= 0.0 and Vector2(main.player.global_position.x - f.x, main.player.global_position.z - f.z).length() < 8.0:
		main.win()


func spin(delta: float) -> void:
	rotor.rotation.y += delta * 26.0
	tail_rotor.rotation.x += delta * 40.0


func status() -> String:
	if left <= 0.0:
		return "HELİKOPTERE KOŞ!"
	if not in_area():
		return "Piste dön! (%d sn kaldı)" % int(ceil(left))
	return "Helikopter: %d sn" % int(ceil(left))
