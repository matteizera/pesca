extends SceneTree
## Valida os eventos da história (M4): joga os 7 dias pelo StoryDirector e o final ruim.
## Uso: <godot_console> --headless --path pesca-e-compania --script res://tests/test_m4.gd

var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _play_good_path()
	await _play_bad_ending()
	await create_timer(0.5).timeout  # deixa as falas pendentes terminarem antes de sair
	print("%d falha(s)" % _failures.size())
	quit(1 if not _failures.is_empty() else 0)


func _setup() -> Node:
	var main: Node = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var cycle: DayCycle = main.get_node("DayCycle")
	cycle.sleep_fade_seconds = 0.05
	cycle.sleep_black_seconds = 0.05
	cycle.hours_per_second = 1000.0
	var director: StoryDirector = main.get_node("StoryDirector")
	director.line_time_scale = 0.02
	await _until(func() -> bool: return director._built, 3.0)
	return main


func _play_good_path() -> void:
	var main: Node = await _setup()
	var cycle: DayCycle = main.get_node("DayCycle")
	var director: StoryDirector = main.get_node("StoryDirector")
	var player: Player = main.get_node("Player")
	var rod: FishingRod = player.rod
	var bed: Interactable = main.get_node("Island/Cabin/Bed/Interactable")
	var lamp: LighthouseLamp = main.get_node("Island/Lighthouse/Lamp")
	var tainha: FishSpecies = load("res://src/fishing/species/tainha.tres")
	var shark: FishSpecies = director.shark_species
	_check(director._built and shark != null, "diretor montado, com o tubarão")

	# Dia 1: pesca e passos na vila.
	rod.fish_caught.emit(tainha, 1.0)
	rod.fish_caught.emit(tainha, 1.0)
	_check(cycle.is_event_active(&"vila_passos"), "dia 1: depois de pescar, ir à vila")
	player.teleport(Transform3D(Basis.IDENTITY, director._village_center() + Vector3(0, 1, 0)))
	await _until(func() -> bool: return cycle.can_sleep(), 10.0)
	_check(cycle.can_sleep(), "dia 1: os passos na vila levam à hora de dormir")
	await _sleep(cycle, bed, player)

	# Dia 2: o tubarão.
	_check(cycle.day == 2 and rod.forced_species == shark, "dia 2: a próxima mordida é o tubarão")
	rod.fish_caught.emit(shark, 50.0)
	_check(director._shark_jaw.current_animation == "mordida", "dia 2: o tubarão abre a boca ao aparecer")
	await _until(func() -> bool: return cycle.step_index == 1, 5.0)
	_check(cycle.step_index == 1 and director._shark.visible and rod.forced_species == null, "dia 2: o tubarão fala e fica no píer")
	rod.fish_caught.emit(tainha, 1.0)
	_check(cycle.is_event_active(&"tubarao_pago") and director._shark_use.collision_layer == 1, "dia 2: com o peixe, dá para entregar")
	director._shark_use.interact(player)
	var shark_jaw: AnimationPlayer = director._shark_jaw
	_check(shark_jaw.current_animation == "mordida" and is_zero_approx(shark_jaw.current_animation_position), "dia 2: a mordida reinicia ao entregar o peixe")
	await _until(func() -> bool: return cycle.can_sleep(), 5.0)
	_check(cycle.can_sleep() and not director._shark.visible, "dia 2: pago, o tubarão some e é hora de dormir")
	await _sleep(cycle, bed, player)

	# Dia 3: lanterna, farol apagado, vultos e o polvo.
	_check(cycle.day == 3 and director._lantern.visible and not director.has_lantern, "dia 3: lanterna na cabana")
	director._lantern_use.interact(player)
	_check(director.has_lantern and director._flashlight.visible, "dia 3: pegou a lanterna, acesa")
	rod.fish_caught.emit(tainha, 1.0)
	rod.fish_caught.emit(tainha, 1.0)
	_check(cycle.is_event_active(&"polvo_farol") and not lamp.powered, "dia 3: à noite o farol apaga")
	_check(director._figures.size() == 5, "dia 3: vultos no caminho do farol")
	var figure: Node3D = director._figures[0]
	player.teleport(Transform3D(Basis.IDENTITY, figure.global_position + Vector3(2, 1, 0)))
	await process_frame
	await process_frame
	await create_timer(1.2).timeout
	_check(not figure.visible, "dia 3: o espírito some em fade quando o jogador chega perto")
	var lighthouse_door: Interactable = main.get_node("Island/Lighthouse/Door/Interactable")
	_check(lighthouse_door.prompt == "Entrar no farol", "dia 3: a porta do farol deixa entrar")
	lighthouse_door.interact(player)
	await _until(func() -> bool: return cycle.day == 4, 8.0)
	_check(cycle.day == 4 and lamp.powered and director._figures.is_empty(), "dia 3: religou o farol, o polvo atacou e o jogador acordou no dia 4")

	# Dia 4: o tubarão fala da arma; a porta da casa abandonada abre.
	_check(rod.forced_species == shark, "dia 4: o tubarão volta na próxima mordida")
	rod.fish_caught.emit(shark, 50.0)
	_check(director._shark_jaw.current_animation == "mordida", "dia 4: o tubarão abre a boca ao voltar")
	await _until(func() -> bool: return cycle.is_event_active(&"arma_pega"), 5.0)
	_check(cycle.is_event_active(&"arma_pega"), "dia 4: o tubarão conta da arma")
	_check(is_zero_approx(director._village_door.rotation_degrees.y) and director._gun_use.collision_layer == 0, "dia 4: a porta da casa abandonada está fechada")
	player.teleport(Transform3D(Basis.IDENTITY, director._village_door.global_position + Vector3(0, 1, 4)))
	await create_timer(1.8).timeout
	_check(director._village_door.rotation_degrees.y < -90.0 and director._gun_use.collision_layer == 1, "dia 4: a porta abre sozinha e a arma fica pegável")
	director._gun_use.interact(player)
	await _until(func() -> bool: return cycle.can_sleep(), 5.0)
	_check(cycle.can_sleep() and director.has_gun, "dia 4: pegou a arma e a carta")
	await _sleep(cycle, bed, player)

	# Dia 5: alçapão trancado, chave e o ataque.
	var hatch: Interactable = director._hatch_use
	hatch.interact(player)
	await _until(func() -> bool: return cycle.is_event_active(&"polvo_bunker"), 5.0)
	_check(cycle.is_event_active(&"polvo_bunker") and director._key.visible, "dia 5: alçapão trancado, procurar a chave")
	director._key_use.interact(player)
	await _until(func() -> bool: return cycle.day == 6, 8.0)
	_check(cycle.day == 6 and director.has_key and not director.has_lantern, "dia 5: o polvo ataca, o tubarão salva, acorda no dia 6 sem lanterna")

	# Dia 6: labirinto, lanterna e o tiro.
	_check(hatch.prompt == "Descer pelo alçapão", "dia 6: o alçapão abre com a chave")
	hatch.interact(player)
	await _until(func() -> bool: return player.global_position.y < -40.0 and not director._busy, 5.0)
	_check(player.global_position.y < -40.0, "dia 6: desceu para o labirinto")
	director._maze_lantern_use.interact(player)
	_check(cycle.is_event_active(&"polvo_morto") and director.has_lantern, "dia 6: reencontrou a lanterna")
	await _aim_at_keeper(director, player, true)
	await _until(func() -> bool: return cycle.day == 7, 8.0)
	_check(cycle.day == 7 and director.ending == &"", "dia 6: acertou o polvo e acordou no dia 7")

	# Dia 7: o barco e a carta.
	player.teleport(Transform3D(Basis.IDENTITY, (main.get_node("Island/Pier") as Node3D).global_position + Vector3(0, 1.5, 0)))
	await _until(func() -> bool: return cycle.is_event_active(&"carta_enviada"), 6.0)
	_check(cycle.is_event_active(&"carta_enviada") and director._boat.visible, "dia 7: o barco chegou")
	_check(director._boat.global_position.distance_to(director._boat_dock_position()) < 0.5, "dia 7: o barco encostou no píer")
	director._boat_use.interact(player)
	await _until(func() -> bool: return director.ending != &"", 5.0)
	_check(director.ending == &"bom" and cycle.objective_text() == "Fim.", "dia 7: carta enviada, final bom")
	main.queue_free()
	await process_frame


func _play_bad_ending() -> void:
	var main: Node = await _setup()
	var cycle: DayCycle = main.get_node("DayCycle")
	var director: StoryDirector = main.get_node("StoryDirector")
	var player: Player = main.get_node("Player")
	cycle.day = 6
	cycle.step_index = 1
	director._on_step_started(cycle.current_step())
	await _aim_at_keeper(director, player, false)
	await _until(func() -> bool: return director.ending != &"", 5.0)
	_check(director.ending == &"ruim" and director._end_layer.visible, "errou o tiro: final ruim")
	main.queue_free()
	await process_frame


## Põe o jogador na frente do caseiro, espera a mira e atira no polvo (ou para longe dele).
func _aim_at_keeper(director: StoryDirector, player: Player, hit: bool) -> void:
	var keeper: Node3D = director._keeper
	var maze: Maze = director._maze
	# O caseiro fica no fim de um corredor norte-sul: o jogador entra 4 m ao norte.
	var stand: Vector3 = keeper.global_position + maze.global_basis.z * -4.0
	player.teleport(Transform3D(Basis.IDENTITY, stand + Vector3(0, 0.1, 0)))
	await _until(func() -> bool: return director.is_aiming, 5.0)
	_check(director.is_aiming, "o caseiro aparece e a mira liga")
	var camera: Camera3D = player.get_node("Head/Camera3D")
	var target: Vector3 = director._octopus_body.global_position + Vector3(0, 0.12, 0)
	if not hit:
		target += Vector3(3.0, 2.0, 0.0)
	var flat := Vector3(target.x, player.global_position.y, target.z)
	player.look_at(flat)
	await process_frame
	var to_target: Vector3 = target - camera.global_position
	var head: Node3D = player.get_node("Head")
	head.rotation.x = atan2(to_target.y, Vector2(to_target.x, to_target.z).length())
	await physics_frame
	var click := InputEventAction.new()
	click.action = &"cast"
	click.pressed = true
	Input.parse_input_event(click)
	await process_frame
	var release := InputEventAction.new()
	release.action = &"cast"
	release.pressed = false
	Input.parse_input_event(release)


func _sleep(cycle: DayCycle, bed: Interactable, player: Player) -> void:
	var day: int = cycle.day
	bed.interact(player)
	await _until(func() -> bool: return cycle.day == day + 1 and not cycle.is_sleeping, 3.0)


func _until(condition: Callable, timeout: float) -> void:
	var end: int = Time.get_ticks_msec() + int(timeout * 1000.0)
	while not condition.call() and Time.get_ticks_msec() < end:
		await process_frame


func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)
