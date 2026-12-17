extends Node3D
## Sehirdeki elektrikli su birikintileri ve titreyen neonlar.
## Dongu: sakin -> kivilcim (uyari) -> carpar. Yaratiklar da carpilir: onlari icine cek!

const CALM := 2.4
const WARN := 0.8
const LIVE := 1.3
const TICK := 0.4
const DMG := 9.0

var main
var tick := 0.0


func phase(s: Dictionary) -> int:
	var t := fmod(s.t, CALM + WARN + LIVE)
	return 0 if t < CALM else (1 if t < CALM + WARN else 2)


func _process(delta: float) -> void:
	for n in main.info.neon:
		# arizali neon: cogu zaman yanik, arada kisa kisa soner
		var on := sin(main.time * 1.7 + n.light.position.x) > -0.75 or randf() < 0.4
		n.light.light_energy = n.e if on else n.e * 0.1
		if n.label:
			n.label.modulate.a = 1.0 if on else 0.25
	tick -= delta
	var hit := tick <= 0.0
	if hit:
		tick = TICK
	var pp: Vector3 = main.player.global_position
	for s in main.info.shocks:
		var was := phase(s)
		s.t += delta
		var ph := phase(s)
		var near: bool = pp.distance_to(s.pos) < 60.0
		var power: float = [0.0, 0.35, 1.0][ph]
		s.mat.set_shader_parameter("power", power * randf_range(0.6, 1.0))
		s.light.light_energy = power * randf_range(2.0, 5.0)
		if not near:
			continue
		if ph == 1 and was == 0:
			Sfx.at("elektrik", s.pos, -10.0, 1.5)
		elif ph == 2:
			if was == 1:
				Sfx.at("elektrik", s.pos, 0.0)
			if randf() < delta * 22.0:
				var a := randf() * TAU
				var b := a + randf_range(1.5, 4.5)
				var r: float = s.r * 0.9
				main.beam(s.pos + Vector3(cos(a) * r, 0.1, sin(a) * r), s.pos + Vector3(cos(b) * r, randf_range(0.1, 0.7), sin(b) * r), Color(0.55, 0.85, 1.0), 0.07)
			if hit:
				shock(s)


func shock(s: Dictionary) -> void:
	var p = main.player
	# ziplayarak ustunden gecilebilir
	if wet(p.global_position, s) and not p.dead:
		if p.rage_t <= 0.0 and p.dash_safe <= 0.0:
			p.cold_t = max(p.cold_t, 0.35)
			main.hud.msg("Elektrik! Sudan çık ya da zıpla.", 1.2)
		p.damage(DMG)
	for c in get_tree().get_nodes_in_group("creatures"):
		if not c.fly and wet(c.global_position, s):
			c.take_damage(16.0 * main.level_hp(), "zap")
			if is_instance_valid(c) and not c.dead:
				c.slow_t = max(c.slow_t, 0.4)


func wet(p: Vector3, s: Dictionary) -> bool:
	return Vector2(p.x - s.pos.x, p.z - s.pos.z).length() < s.r and p.y - s.pos.y < 0.45
