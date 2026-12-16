extends Node3D
## Olen yaratiklardan dusen mermi ve can. Yaklasinca oyuncuya ucar.

const VX = preload("res://scripts/vx.gd")
const LIFE := 25.0
const MAX := 24

var main
var items := []


func spawn(pos: Vector3, kind: String) -> void:
	if items.size() >= MAX:
		items[0].node.queue_free()
		items.remove_at(0)
	var n := Node3D.new()
	add_child(n)
	n.global_position = pos
	if kind == "ammo":
		VX.add(n, VX.boxmesh(Vector3(0.34, 0.22, 0.22)), VX.pbr(Color(0.2, 0.28, 0.3), 0.4, 0.6))
		VX.add(n, VX.boxmesh(Vector3(0.36, 0.07, 0.24)), VX.pbr(Color(0.3, 0.85, 1.0), 0.3, 0.0, 2.0))
	else:
		var m := VX.pbr(Color(0.3, 1.0, 0.45), 0.3, 0.0, 2.0)
		VX.add(n, VX.boxmesh(Vector3(0.36, 0.12, 0.12)), m)
		VX.add(n, VX.boxmesh(Vector3(0.12, 0.36, 0.12)), m)
	items.append({"node": n, "kind": kind, "life": LIFE, "y": pos.y})


func clear() -> void:
	for it in items:
		it.node.queue_free()
	items.clear()


func _process(delta: float) -> void:
	var p = main.player
	var chest: Vector3 = p.global_position + Vector3.UP * 0.9
	for i in range(items.size() - 1, -1, -1):
		var it: Dictionary = items[i]
		var n: Node3D = it.node
		it.life -= delta
		n.rotation.y += delta * 2.5
		n.visible = it.life > 4.0 or int(it.life * 8.0) % 2 == 0
		var d := n.global_position.distance_to(chest)
		var wanted: bool = not p.dead and (p.needs_ammo() if it.kind == "ammo" else p.health < p.max_health)
		if wanted and d < 4.5:
			n.global_position = n.global_position.move_toward(chest, delta * 14.0)
		else:
			n.global_position.y = it.y + sin(main.time * 3.0 + i) * 0.08
		if wanted and d < 0.9:
			if it.kind == "ammo":
				p.gain_ammo(0.25)
			else:
				p.heal(20.0)
			Sfx.play("topla", -4.0, 1.0 if it.kind == "ammo" else 1.25)
		elif it.life > 0.0:
			continue
		n.queue_free()
		items.remove_at(i)
