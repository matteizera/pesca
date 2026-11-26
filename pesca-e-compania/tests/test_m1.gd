extends SceneTree
## Valida o M1: ilha montada, interação com a porta da cabana, porta trancada do farol e respawn da água.
## Uso: <godot_console> --headless --path pesca-e-compania --script res://tests/test_m1.gd

var _failures: Array[String] = []
var _last_prompt: String = ""
var _last_message: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Node = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var player := main.get_node("Player") as Player
	player.focus_changed.connect(func(p: String) -> void: _last_prompt = p)
	player.message_shown.connect(func(m: String) -> void: _last_message = m)

	for path: String in ["Island/Cabin", "Island/Lighthouse", "Island/Pier/FishingSpot", "Island/Water", "Island/SpawnPoint"]:
		_check(main.has_node(path), "%s existe" % path)

	await _frames(20)
	_check(player.is_on_floor(), "jogador começa no chão da ilha")

	# Porta da cabana: olhar para ela, abrir, fechar.
	var hinge: Node3D = main.get_node("Island/Cabin/DoorHinge")
	var door_pos: Vector3 = hinge.get_node("DoorBody").global_position
	_place_facing(player, door_pos + Vector3(0, -1, 1.6), door_pos)
	await _frames(5)
	_check(_last_prompt == "Abrir porta", "mira na porta mostra 'Abrir porta' (veio '%s')" % _last_prompt)
	await _press_interact()
	await _frames(50)
	_check(absf(hinge.rotation_degrees.y - 95.0) < 1.0, "porta abre (%.1f°)" % hinge.rotation_degrees.y)
	# Aberta, a porta fica para dentro da cabana: mirar nela de novo.
	_place_facing(player, door_pos + Vector3(0, -1, 1.6), hinge.get_node("DoorBody").global_position)
	await _frames(5)
	_check(_last_prompt == "Fechar porta", "mira na porta aberta mostra 'Fechar porta' (veio '%s')" % _last_prompt)
	await _press_interact()
	await _frames(50)
	_check(absf(hinge.rotation_degrees.y) < 1.0, "porta fecha")

	# Porta do farol: trancada.
	var lh_door: Node3D = main.get_node("Island/Lighthouse/Door")
	var outward: Vector3 = lh_door.global_basis.z.normalized()
	_place_facing(player, lh_door.global_position + outward * 1.8 + Vector3(0, -0.6, 0), lh_door.global_position)
	await _frames(5)
	_check(_last_prompt == "Abrir porta do farol", "mira na porta do farol (veio '%s')" % _last_prompt)
	await _press_interact()
	_check(_last_message.contains("Trancada"), "porta do farol está trancada")

	# Cair na água volta para o spawn.
	var spawn: Vector3 = main.get_node("Island/SpawnPoint").global_position
	player.teleport(Transform3D(Basis.IDENTITY, Vector3(0, 2, 45)))
	await _frames(90)
	_check(player.global_position.distance_to(spawn) < 1.0, "cair na água leva ao spawn")

	print("%d falha(s)" % _failures.size())
	quit(1 if not _failures.is_empty() else 0)


func _place_facing(player: Player, feet: Vector3, target: Vector3) -> void:
	player.teleport(Transform3D(Basis.IDENTITY, feet))
	var flat := Vector3(target.x, feet.y, target.z)
	player.look_at(flat, Vector3.UP)


func _press_interact() -> void:
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(2)
	var up := InputEventAction.new()
	up.action = "interact"
	Input.parse_input_event(up)
	await _frames(1)


func _frames(n: int) -> void:
	for i: int in n:
		await physics_frame


func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)
