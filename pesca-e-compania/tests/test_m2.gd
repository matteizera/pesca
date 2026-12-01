extends SceneTree
## Valida o M2: espécies, minigame de tensão e o ciclo completo de pesca no píer.
## Uso: <godot_console> --headless --path pesca-e-compania --script res://tests/test_m2.gd

const DT: float = 1.0 / 60.0

var _failures: Array[String] = []
var _messages: Array[String] = []
var _caught: Array[FishSpecies] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Node = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var player := main.get_node("Player") as Player
	var rod: FishingRod = player.rod
	rod.message.connect(func(m: String) -> void: _messages.append(m))
	rod.fish_caught.connect(func(s: FishSpecies, _w: float) -> void: _caught.append(s))
	rod.rng.seed = 42

	_check(rod.species_pool.size() == 3, "3 espécies no sorteio")
	_check(not rod.species_pool.any(func(s: FishSpecies) -> bool: return s.is_anomaly), "nenhuma espécie 'errada' no sorteio (o Peixe pálido saiu)")
	_test_minigame(rod.species_pool)
	_check(FishingRod.bent_tip_offset(0.0, 1.4).is_equal_approx(Vector3(0, 1.4, 0)), "sem curva a ponta fica reta")
	var bent: Vector3 = FishingRod.bent_tip_offset(90.0, 1.4)
	_check(bent.is_equal_approx(Vector3(0, 1.4 / (PI / 2), -1.4 / (PI / 2))), "curva de 90° leva a ponta para -Z (%s)" % bent)
	_check(rod.get_node("Model/Pole").mesh is ArrayMesh, "vara usa a malha deformável do plugin")
	var side := Vector3(1, -0.5, 0)
	var turned: Vector3 = FishingRod.bent_tip_offset(60.0, 1.4).rotated(Vector3.UP, FishingRod.bend_heading_towards(side))
	_check(turned.x > 0.3 and absf(turned.z) < 0.01, "girar a haste leva a curva para o lado pedido (%s)" % turned)

	await _frames(20)

	# Equipar.
	_check(rod.state == FishingRod.State.HIDDEN and not rod.visible, "vara começa guardada")
	await _tap("toggle_rod")
	_check(rod.state == FishingRod.State.IDLE and rod.visible, "Q equipa a vara")

	# Lançar em terra.
	var spawn: Marker3D = main.get_node("Island/SpawnPoint")
	_place(player, spawn.global_position, spawn.global_position + Vector3.LEFT)
	await _cast(0.5)
	await create_timer(rod.cast_flight_time + 0.3).timeout
	_check(rod.state == FishingRod.State.IDLE and _messages.back().contains("terra"), "boia em terra volta (msg '%s')" % _messages.back())

	# Pescar na ponta do píer.
	rod.bite_delay_range = Vector2(0.4, 0.4)
	var fishing_spot: Marker3D = main.get_node("Island/Pier/FishingSpot")
	_place(player, fishing_spot.global_position, fishing_spot.global_position - fishing_spot.global_basis.z)
	await _cast(1.0)
	await create_timer(rod.cast_flight_time + 0.1).timeout
	_check(rod.state == FishingRod.State.WAITING, "boia na água espera mordida")
	var before: Vector3 = player.global_position
	Input.action_press("move_forward")
	await create_timer(0.4).timeout
	Input.action_release("move_forward")
	_check(player.global_position.distance_to(before) < 0.05, "jogador fica parado com a linha na água")
	await _wait_state(rod, FishingRod.State.BITE, 2.0)
	_check(rod.state == FishingRod.State.BITE, "peixe morde")
	await _tap("cast")
	_check(rod.state == FishingRod.State.REELING, "apertar na mordida fisga")

	# Briga: mover o mouse até o círculo e clicar quando o anel encher.
	var yaw_before: float = player.rotation.y
	var game: ReelMinigame = rod.minigame
	# Os círculos seguintes dependem de quantos quadros rodaram (o rng também anima a boia);
	# fixa o primeiro bem à direita para sempre haver o que medir na mira da vara.
	game.target = Vector2(0.5, game.target.y)
	Engine.time_scale = 4.0  # A briga agora é longa; acelera o relógio do jogo.
	var deadline: int = Time.get_ticks_msec() + 60000
	var max_bend: int = 0
	var tip_straight := Vector3(0, 1.4, 0)
	var max_tip_shift: float = 0.0
	var model: Node3D = rod.get_node("Model")
	var rest_yaw: float = deg_to_rad(-8.0)
	var bobber: Node3D = rod.get_node("Bobber")
	var bend_samples: int = 0
	var bend_towards_bobber: int = 0
	var aim_samples: int = 0
	var aim_correct: int = 0
	var stage_started: float = 0.0
	var stage_hits: int = 0
	var yank_bend_gains: Array[int] = []
	var yank_pitch_gains: Array[float] = []
	var bobber_distances: Array[float] = [_flat_distance(bobber.global_position, player.global_position)]
	while rod.state == FishingRod.State.REELING and Time.get_ticks_msec() < deadline:
		var bend_now: int = rod.get_node("Model/Bend").bending_angle
		max_bend = maxi(max_bend, bend_now)
		var tip: Vector3 = rod.get_node("Model/Tip").position
		max_tip_shift = maxf(max_tip_shift, tip.distance_to(tip_straight))
		if bend_now >= 20:
			# A ponta sai da linha reta para o lado da boia (no plano perpendicular à vara).
			var tip_side := Vector2(tip.x, tip.z)
			var to_bobber: Vector3 = model.to_local(bobber.global_position)
			bend_samples += 1
			if tip_side.normalized().dot(Vector2(to_bobber.x, to_bobber.z).normalized()) > 0.9:
				bend_towards_bobber += 1
		if game.hits != stage_hits:
			stage_hits = game.hits
			stage_started = Time.get_ticks_msec()
		if (Time.get_ticks_msec() - stage_started) * Engine.time_scale > 1500.0 and absf(game.target.x) > 0.3:
			aim_samples += 1
			if signf(model.rotation.y - rest_yaw) == -signf(game.target.x):
				aim_correct += 1
		var to_target: Vector2 = game.target - game.reticle
		var motion := InputEventMouseMotion.new()
		motion.screen_relative = to_target.limit_length(0.03) / rod.reticle_sensitivity
		Input.parse_input_event(motion)
		await process_frame
		if rod.state == FishingRod.State.REELING and game.is_ready:
			bobber_distances.append(_flat_distance(bobber.global_position, player.global_position))
			var bend_before: int = rod.get_node("Model/Bend").bending_angle
			var pitch_before: float = model.rotation.x
			await _click()
			# Tranco: logo depois do clique a vara sobe e curva bem mais.
			var bend_peak: int = 0
			var pitch_peak: float = -INF
			var until: int = Time.get_ticks_msec() + int(rod.yank_duration * 1000.0 / Engine.time_scale)
			while Time.get_ticks_msec() < until:
				bend_peak = maxi(bend_peak, rod.get_node("Model/Bend").bending_angle)
				pitch_peak = maxf(pitch_peak, model.rotation.x)
				await process_frame
			yank_bend_gains.append(bend_peak - bend_before)
			yank_pitch_gains.append(rad_to_deg(pitch_peak - pitch_before))
	Engine.time_scale = 1.0
	_check(_caught.size() == 1, "peixe pescado (msg '%s')" % _messages.back())
	_check(is_equal_approx(player.rotation.y, yaw_before), "mouse na briga não gira a câmera")
	_check(rod.state == FishingRod.State.IDLE, "vara volta ao normal")
	_check(max_bend >= rod.bend_min_degrees - 5, "vara curva na briga (máx. %d°)" % max_bend)
	_check(max_tip_shift > 0.2, "ponta da linha acompanha a curva (%.2f m)" % max_tip_shift)
	_check(bend_samples > 0 and bend_towards_bobber >= bend_samples * 0.9, "vara curva para o lado da boia (%d/%d quadros)" % [bend_towards_bobber, bend_samples])
	_check(aim_samples > 0 and aim_correct >= aim_samples * 0.9, "vara aponta para o lado do círculo (%d/%d quadros)" % [aim_correct, aim_samples])
	# O último tranco pesca o peixe: a briga acaba e a curva base já volta a zero, então ganha menos.
	var middle_gains: Array[int] = yank_bend_gains.slice(0, -1)
	_check(yank_bend_gains.size() >= 2 and middle_gains.all(func(g: int) -> bool: return g >= 30) and yank_bend_gains.back() >= 15, "tranco curva muito a vara (+%s°)" % str(yank_bend_gains))
	_check(not yank_pitch_gains.is_empty() and yank_pitch_gains.all(func(g: float) -> bool: return g >= 15.0), "tranco puxa a vara para trás (%s°)" % str(yank_pitch_gains.map(func(g: float) -> String: return "+%.0f" % g)))
	var closer: bool = true
	for i: int in range(2, bobber_distances.size()):
		closer = closer and bobber_distances[i] < bobber_distances[i - 1]
	_check(closer and bobber_distances.back() < bobber_distances[0] * 0.6, "boia se aproxima a cada etapa (%s)" % str(bobber_distances.map(func(d: float) -> String: return "%.1f" % d)))
	await create_timer(1.0).timeout
	_check(rod.get_node("Model/Bend").bending_angle <= 1, "vara volta reta depois da briga")

	# Perder a mordida.
	await _cast(1.0)
	await _wait_state(rod, FishingRod.State.BITE, 3.0)
	await create_timer(rod.bite_window + 0.2).timeout
	_check(rod.state == FishingRod.State.IDLE and _messages.back() == "Escapou.", "não fisgar a tempo perde o peixe")

	print("%d falha(s)" % _failures.size())
	quit(1 if not _failures.is_empty() else 0)


func _test_minigame(pool: Array[FishSpecies]) -> void:
	# Jogador simulado: mouse a 1 unidade/s até o alvo, clica 0,4 s depois de o anel encher.
	for fish: FishSpecies in pool:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var weight: float = fish.weight_range_kg.y
		var game := ReelMinigame.new(fish, weight, rng)
		var result := ReelMinigame.Result.ONGOING
		var t: float = 0.0
		var ready_for: float = 0.0
		while result == ReelMinigame.Result.ONGOING and t < 180.0:
			game.move_reticle((game.target - game.reticle).limit_length(1.0 * DT))
			ready_for = ready_for + DT if game.is_ready else 0.0
			if ready_for >= 0.4:
				game.pull()
				ready_for = 0.0
			result = game.step(DT)
			t += DT
		_check(result == ReelMinigame.Result.CAUGHT, "%s de %.1f kg é pescável (%d puxões de %.2fs, %.1fs no total)" % [fish.display_name, weight, game.hits_required, game.hold_required, t])

	var strong: FishSpecies = pool[2]
	var idle := ReelMinigame.new(strong, 5.0, RandomNumberGenerator.new())
	var r := ReelMinigame.Result.ONGOING
	while r == ReelMinigame.Result.ONGOING:
		r = idle.step(DT)
	_check(r == ReelMinigame.Result.LINE_BROKE, "parado fora do círculo arrebenta a linha")

	# Tempo dentro do círculo: 3 s fixos para qualquer peixe; fora ele volta na mesma velocidade.
	var calm := FishSpecies.new()
	calm.strength = 0.0
	var game := ReelMinigame.new(calm, 5.0, RandomNumberGenerator.new())
	_check(is_equal_approx(game.hold_required, 3.0), "peixe de 5 kg exige 3 s no círculo (veio %.2f)" % game.hold_required)
	var heavy := ReelMinigame.new(calm, 60.0, RandomNumberGenerator.new())
	_check(is_equal_approx(heavy.hold_required, 3.0), "peixe de 60 kg também exige 3 s (veio %.2f)" % heavy.hold_required)
	var shark: FishSpecies = load("res://src/fishing/species/tubarao.tres")
	var shark_game := ReelMinigame.new(shark, 50.0, RandomNumberGenerator.new())
	_check(shark_game.hits_required == 1, "tubarão tem só 1 etapa (veio %d)" % shark_game.hits_required)
	game.reticle = game.target
	game.move_reticle(Vector2.ZERO)
	_hold(game, 2.0)
	_check(game.is_aligned and not game.is_ready, "clique ainda não vale antes do tempo")
	_check(not game.pull() and game.hits == 0 and game.tension > 0.2, "clique antes do tempo é erro e sobe a tensão")
	var tension_before: float = game.tension
	game.move_reticle(Vector2(ReelMinigame.ARENA * 2.0, 0.0) * signf(-game.target.x + 0.001))
	_leave(game, 1.0)
	_check(absf(game.hold_time - 1.0) < 0.05, "fora do círculo o tempo desce na mesma velocidade (2,0 → %.2f)" % game.hold_time)
	_check(game.tension > tension_before, "fora do círculo a tensão sobe")
	_check(not game.pull() and game.hits == 0, "clique fora do círculo não conta")
	game.reticle = game.target
	game.move_reticle(Vector2.ZERO)
	_hold(game, 1.9)
	_check(not game.is_ready, "1,0 + 1,9 s ainda não basta")
	_hold(game, 0.15)
	_check(game.is_ready, "completar 3 s libera o clique")
	var old_target: Vector2 = game.target
	_check(game.pull() and game.hits == 1 and game.target != old_target and game.hold_time == 0.0, "clique conta, move o alvo e zera o tempo")


func _leave(game: ReelMinigame, seconds: float) -> void:
	var t: float = 0.0
	while t < seconds:
		game.step(DT)
		t += DT


func _hold(game: ReelMinigame, seconds: float) -> void:
	var t: float = 0.0
	while t < seconds:
		game.move_reticle(game.target - game.reticle)
		game.step(DT)
		t += DT


func _click() -> void:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	Input.parse_input_event(down)
	await process_frame
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	Input.parse_input_event(up)
	await process_frame


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _place(player: Player, feet: Vector3, look_target: Vector3) -> void:
	player.teleport(Transform3D(Basis.IDENTITY, feet))
	player.look_at(Vector3(look_target.x, feet.y, look_target.z), Vector3.UP)


func _cast(hold_seconds: float) -> void:
	await process_frame
	Input.action_press("cast")
	await create_timer(hold_seconds).timeout
	await process_frame
	Input.action_release("cast")
	await process_frame
	await process_frame


func _tap(action: String) -> void:
	await process_frame
	Input.action_press(action)
	await process_frame
	await process_frame
	Input.action_release(action)
	await process_frame


func _wait_state(rod: FishingRod, state: FishingRod.State, timeout: float) -> void:
	var deadline: int = Time.get_ticks_msec() + int(timeout * 1000.0)
	while rod.state != state and Time.get_ticks_msec() < deadline:
		await process_frame


func _frames(n: int) -> void:
	for i: int in n:
		await physics_frame


func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)
