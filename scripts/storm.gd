extends Node3D
## Arkadan gelip vadiyi yutan firtina. Duran oyuncuya yetisir, icinde can yakar.

const VX = preload("res://scripts/vx.gd")
const MapB = preload("res://scripts/map.gd")

const START_GAP := 45.0   # basladiginda oyuncunun bu kadar gerisinde
const MAX_GAP := 80.0     # oyuncu ne kadar kosarsa kossun daha geride kalmaz
const SPEED_MIN := 2.4
const SPEED_MAX := 4.2
const HOLD_Z := MapB.Z_END + 34.0  # finalde pistin onunde durur
const DAMAGE := 11.0

var main
var z := 0.0
var active := false
var mats := []
var flash := 0.0
var flash_t := 3.0
var hurt_t := 0.0
var base_fog := 0.0045
var base_col := Color.WHITE


func _ready() -> void:
	var sh: Shader = load("res://shaders/storm.gdshader")
	var q := QuadMesh.new()
	q.size = Vector2(460, 130)
	for i in 5:
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("noise_tex", VX.noise_tex(0.02, 256, false, 21))
		m.set_shader_parameter("offset", i * 0.31)
		m.set_shader_parameter("density", 0.8 + i * 0.12)
		m.render_priority = -i
		var mi := VX.add(self, q, m, Vector3(0, 0, i * 7.0))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mats.append(m)
	base_fog = Game.world_env.fog_density
	base_col = Game.world_env.fog_light_color
	place(MapB.Z_START + START_GAP)


func place(nz: float) -> void:
	z = nz
	position = Vector3(0, MapB.ph(clamp(z, MapB.Z_END, MapB.Z_START)) + 48.0, z)


func gap() -> float:
	return z - main.player.global_position.z


func speed() -> float:
	return lerp(SPEED_MIN, SPEED_MAX, main.progress()) * [0.8, 1.0, 1.2][Game.values.difficulty]


func _process(delta: float) -> void:
	var g := gap()
	if active:
		var nz: float = min(z - speed() * delta, main.player.global_position.z + MAX_GAP)
		place(max(nz, HOLD_Z))
		g = gap()
		hurt(g, delta)
	# yaklastikca hava kapanir
	var near: float = clamp(1.0 - g / 45.0, 0.0, 1.0)
	var env: Environment = Game.world_env
	env.fog_density = lerp(base_fog, 0.075, near * near)
	env.fog_light_color = base_col.lerp(Color(0.34, 0.22, 0.17), near)
	Sfx.loop("firtina", lerp(-30.0, 0.0, clamp(1.0 - g / 75.0, 0.0, 1.0)) if active else -60.0)
	# simsek
	flash = move_toward(flash, 0.0, delta * 3.5)
	flash_t -= delta
	if flash_t <= 0.0:
		flash_t = randf_range(4.0, 10.0)
		flash = randf_range(0.5, 1.0)
		if active:
			Sfx.play("gok", lerp(-20.0, -5.0, clamp(1.0 - g / 80.0, 0.0, 1.0)), 1.0, 0.2)
	for m in mats:
		m.set_shader_parameter("flash", flash)


func hurt(g: float, delta: float) -> void:
	var p = main.player
	if g >= 0.0 or p.dead or main.finished:
		hurt_t = 0.0
		return
	hurt_t -= delta
	if hurt_t <= 0.0:
		hurt_t = 0.5
		# ne kadar icerideyse o kadar sert
		p.damage(DAMAGE * 0.5 * (1.0 + min(-g / 15.0, 1.5)), true)
		main.hud.msg("FIRTINANIN İÇİNDESİN! İLERİ KOŞ!", 0.8)
