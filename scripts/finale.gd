extends Node3D
## Final: pistte 60 saniye dayan, helikopter tepeden insin, icine bin ve vadiyi yukaridan izle.
## Kaya Kral'i yenersen helikopter hemen iner.

const VX = preload("res://scripts/vx.gd")
const MapB = preload("res://scripts/map.gd")
const HOLD := 60.0
const AREA := 22.0       # bu yaricapin disinda sayac durur
const BOSS_AT := 54.0
const LAND := 12.0       # son bu kadar saniyede helikopter tepeden dik iner
const DROP := 75.0       # inise basladigi yukseklik
const SKID := 2.25       # pistte dururken govdenin yuksekligi
const BOARD_R := 5.5
const FLIGHT := 9.0
const SEAT := Vector3(0.12, 0.45, 0.0)

var main
var active := false
var left := HOLD
var boss
var boss_done := false
var spawn_t := 0.0
var heli: Node3D
var rotor: Node3D
var tail_rotor: Node3D
var cabin: Node3D       # yalnizca binince gorunen kapi cercevesi
var flying := false
var fly_t := 0.0
var cam: Camera3D
var cam_from: Transform3D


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
	# yan kapi: disaridan acik ve icten aydinlik gorunur
	VX.add(heli, VX.boxmesh(Vector3(0.06, 1.5, 1.7)), dark, Vector3(1.36, 0.1, -0.1))
	VX.add(heli, VX.boxmesh(Vector3(0.08, 1.2, 1.4)), VX.pbr(Color(0.42, 0.27, 0.13), 0.8, 0.0, 0.35), Vector3(1.37, 0.1, -0.1))
	# iceriden bakarken: kapi dikmeleri, tavan, zemin ve tutamak
	cabin = Node3D.new()
	cabin.visible = false
	add_child(cabin)
	var frame := VX.pbr(Color(0.13, 0.15, 0.13), 0.7, 0.3)
	for s in [-1.0, 1.0]:
		VX.add(cabin, VX.boxmesh(Vector3(0.16, 2.6, 0.5)), frame, Vector3(1.05, 0.3, s * 1.55))
	VX.add(cabin, VX.boxmesh(Vector3(1.4, 0.3, 4.0)), frame, Vector3(0.55, 1.33, 0))
	VX.add(cabin, VX.boxmesh(Vector3(1.5, 0.12, 4.0)), frame, Vector3(0.5, -0.62, 0))
	VX.add(cabin, VX.boxmesh(Vector3(0.05, 0.04, 2.6)), VX.pbr(Color(0.95, 0.75, 0.1), 0.5), Vector3(1.2, -0.54, 0))
	VX.add(cabin, VX.cyl_m(0.025, 0.025, 0.8), VX.pbr(Color(0.8, 0.8, 0.8), 0.3, 0.8), Vector3(0.95, 0.55, 1.22))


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
	main.hud.set_prompt("")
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
	main.hud.banner(Game.info().boss + " YENİLDİ!", "Helikopter iniyor!")
	main.hud.banner_fade(3.0)


func landed() -> bool:
	return active and left <= 0.0


func dist_to_pad() -> float:
	var f: Vector3 = main.info.finish
	return Vector2(main.player.global_position.x - f.x, main.player.global_position.z - f.z).length()


func can_board() -> bool:
	return landed() and not flying and not main.player.dead and dist_to_pad() < BOARD_R


func _process(delta: float) -> void:
	if flying:
		fly(delta)
		return
	if not active or main.finished:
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
	if left < LAND:
		# tam pistin ustunden dik iner, yere yaklastikca yavaslar; kapisi guneye, oyuncuya bakar
		var k: float = left / LAND
		heli.visible = true
		spin(delta)
		heli.position = f + Vector3(0, SKID + DROP * k * k, 0)
		heli.rotation = Vector3(0, -PI / 2 + k * 1.1, sin(main.time * 1.7) * 0.05 * k)
		# pervane ruzgari: altinda kalani kenara iter, toz kaldirir
		if heli.position.y - f.y < 14.0 and dist_to_pad() < 3.4:
			var away: Vector3 = main.player.global_position - f
			away.y = 0.0
			away = away.normalized() if away.length() > 0.2 else Vector3.BACK
			main.player.global_position += away * delta * 5.0
		if k < 0.45 and randf() < delta * 9.0:
			var a := randf() * TAU
			main.dust(f + Vector3(cos(a), 0.06, sin(a)) * randf_range(3.0, 7.0))
	main.hud.set_prompt("[E]  Helikoptere bin" if can_board() else "")


## E tusu: yakindaysan icine gir ve havalan
func try_board() -> void:
	if not can_board():
		return
	flying = true
	fly_t = 0.0
	main.win()
	main.hud.set_prompt("")
	main.hud.visible = false
	var p = main.player
	p.set_physics_process(false)
	p.set_process_unhandled_input(false)
	p.tools_root.visible = false
	cam = Camera3D.new()
	cam.fov = 78
	cam.near = 0.05
	cam.far = 700.0
	add_child(cam)
	cam_from = p.cam.global_transform
	cam.global_transform = cam_from
	cam.current = true
	Sfx.play("inis")


## Koltuga gecis, sonra kapidan vadiye bakarak havalanma; asagida firtina vadiyi yutar
func fly(delta: float) -> void:
	fly_t += delta
	var f: Vector3 = main.info.finish
	spin(delta)
	var up: float = max(fly_t - 1.6, 0.0)
	var rise: float = min(up * up * 1.1, 4.0 + up * 7.0)
	heli.position = f + Vector3(-up * 0.9, SKID + rise, -min(up * 1.6, 11.0))
	heli.rotation = Vector3(sin(fly_t * 1.3) * 0.02, -PI / 2 + sin(fly_t * 0.5) * 0.06, sin(fly_t * 1.1) * 0.025)
	cabin.global_transform = heli.global_transform
	# koltuk: kapidan (+x) disari, biraz asagi bakar
	var tilt: float = lerp(-0.1, -0.38, smoothstep(0.0, 4.0, up))
	var seat := heli.global_transform * Transform3D(Basis(Vector3.UP, -PI / 2) * Basis(Vector3.RIGHT, tilt), SEAT)
	var k := smoothstep(0.0, 1.3, fly_t)
	cam.global_transform = cam_from.interpolate_with(seat, k)
	if k > 0.75 and not cabin.visible:
		cabin.visible = true
		heli.visible = false
	Sfx.loop("heli", -5.0)
	if fly_t >= FLIGHT and not main.run_over:
		main.end_run(true)


func spin(delta: float) -> void:
	rotor.rotation.y += delta * 26.0
	tail_rotor.rotation.x += delta * 40.0


func status() -> String:
	if left <= 0.0:
		return "HELİKOPTERE BİN!"
	if not in_area():
		return "Piste dön! (%d sn kaldı)" % int(ceil(left))
	return "Helikopter: %d sn" % int(ceil(left))
