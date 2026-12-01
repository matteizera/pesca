extends SceneTree
## Valida as trilhas, as portas da cabana e do farol e o respawn da água.
## Uso: <godot_console> --headless --path pesca-e-compania --script res://tests/test_m1.gd

const IslandTerrain = preload("res://src/world/island_terrain.gd")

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

	for path: String in ["Island/Village", "Island/Cabin", "Island/Lighthouse", "Island/Pier/FishingSpot", "Island/Bunker", "Island/Water", "Island/SpawnPoint"]:
		_check(main.has_node(path), "%s existe" % path)

	await _frames(20)
	_check(player.is_on_floor(), "jogador começa no chão da ilha")

	# Porta da cabana: olhar para ela, abrir, fechar.
	var hinge: Node3D = main.get_node("Island/Cabin/DoorHinge")
	var door: Node3D = hinge.get_node("DoorBody")
	var door_pos: Vector3 = door.global_position
	var cabin_approach := door_pos + door.global_basis.z.normalized() * 1.6 + Vector3.DOWN
	_place_facing(player, cabin_approach, door_pos)
	await _frames(5)
	_check(_last_prompt == "Abrir porta", "mira na porta mostra 'Abrir porta' (veio '%s')" % _last_prompt)
	await _press_interact()
	await _frames(50)
	_check(absf(hinge.rotation_degrees.y - 95.0) < 1.0, "porta abre (%.1f°)" % hinge.rotation_degrees.y)
	# Aberta, a porta fica para dentro da cabana: mirar nela de novo.
	_place_facing(player, cabin_approach, door.global_position)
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
	var fishing_spot: Marker3D = main.get_node("Island/Pier/FishingSpot")
	var over_sea := fishing_spot.global_position - fishing_spot.global_basis.z.normalized() * 10.0 + Vector3.UP
	player.teleport(Transform3D(Basis.IDENTITY, over_sea))
	await _frames(90)
	_check(player.global_position.distance_to(spawn) < 1.0, "cair na água leva ao spawn")

	var terrain: IslandTerrain = main.get_node("Island/Terrain")
	var farol := terrain.make_trail(IslandTerrain.LIGHTHOUSE_TRAIL)
	var bunker := terrain.make_trail(IslandTerrain.BUNKER_TRAIL)
	var pier := terrain.make_trail(IslandTerrain.PIER_TRAIL)
	_check_distance(farol, 300.0, "vila → farol")
	_check_distance(bunker, 250.0, "vila → bunker")
	_check_distance(pier, 30.0, "píer → vila")

	var village_start := Transform3D(Basis.IDENTITY, IslandTerrain.VILLAGE + Vector3.UP * 0.13)
	player.teleport(village_start)
	await _frames(12)
	_check(await _follow(player, farol), "sobe da vila ao farol sem pular")
	player.teleport(village_start)
	await _frames(12)
	_check(await _follow(player, bunker), "desce da vila até o bunker")
	var sea_exit: Marker3D = main.get_node("Island/Bunker/SeaExit")
	_check(await _walk_to(player, sea_exit.global_position), "atravessa o bunker até a saída marítima")
	var entrance: Marker3D = main.get_node("Island/Bunker/Entrance")
	_check(await _walk_to(player, entrance.global_position), "volta da saída marítima pela mesma passagem")
	_check(await _follow(player, bunker, true), "retorna do bunker à vila")
	player.teleport(Transform3D(Basis.IDENTITY, fishing_spot.global_position))
	await _frames(12)
	_check(await _walk_to(player, IslandTerrain.PIER), "caminha da ponta do píer até a margem")
	_check(await _follow(player, pier, true), "sobe do píer à vila sem pular")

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


func _check_distance(trail: Curve3D, expected: float, route: String) -> void:
	var length := trail.get_baked_length()
	_check(absf(length - expected) < 1.0, "%s tem %.1f m de trilha" % [route, length])


func _follow(player: Player, trail: Curve3D, reverse := false) -> bool:
	var length := trail.get_baked_length()
	var checkpoints := ceili(length / 3.0)
	for index in range(1, checkpoints + 1):
		var offset := length * float(index) / checkpoints
		var goal := trail.sample_baked(length - offset if reverse else offset)
		if not await _walk_to(player, goal):
			return false
	return player.is_on_floor()


func _walk_to(player: Player, goal: Vector3) -> bool:
	Input.action_press("move_forward")
	Input.action_press("sprint")
	var reached := false
	for frame in 360:
		var difference := goal - player.global_position
		difference.y = 0.0
		if difference.length_squared() < 0.22:
			reached = absf(goal.y - player.global_position.y) < 0.7
			break
		player.rotation.y = atan2(-difference.x, -difference.z)
		await physics_frame
	Input.action_release("move_forward")
	Input.action_release("sprint")
	if not reached:
		print("Trajeto interrompido em %s a caminho de %s" % [player.global_position, goal])
	return reached


func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)
