extends SceneTree
## Valida o menu de pausa (Esc) e as dificuldades da pesca.
## Uso: <godot_console> --headless --path pesca-e-compania --script res://tests/test_pause.gd

const DT: float = 1.0 / 60.0

var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_difficulty_rules()

	var main: Node = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var player := main.get_node("Player") as Player
	var menu: CanvasLayer = main.get_node("PauseMenu")
	await process_frame

	_check(not menu.visible and not paused, "menu começa fechado")
	_check(player.rod.difficulty == ReelMinigame.Difficulty.NORMAL, "dificuldade padrão é Padrão")
	await _tap_pause()
	_check(menu.visible and paused, "Esc abre o menu e pausa o jogo")
	(menu.get_node("%Hard") as Button).pressed.emit()
	_check(player.rod.difficulty == ReelMinigame.Difficulty.HARD, "botão Difícil muda a dificuldade")
	_check((menu.get_node("%Hard") as Button).button_pressed and not (menu.get_node("%Normal") as Button).button_pressed, "só o botão escolhido fica marcado")
	_check((menu.get_node("%Info") as Label).text.contains("encolhe"), "descrição do Difícil aparece")
	(menu.get_node("%Resume") as Button).pressed.emit()
	_check(not menu.visible and not paused, "Continuar fecha o menu e despausa")
	await _tap_pause()
	_check(menu.visible and paused, "Esc abre de novo")
	await _tap_pause()
	_check(not menu.visible and not paused, "Esc com o menu aberto fecha")

	# Mão: destro por padrão (vara à direita), canhoto espelha a vara.
	var rod: FishingRod = player.rod
	var model: Node3D = rod.get_node("Model")
	_check(rod.hand == FishingRod.Hand.RIGHT and (menu.get_node("%RightHand") as Button).button_pressed, "padrão é destro")
	await process_frame
	var right_x: float = model.position.x
	_check(right_x > 0.1, "destro: vara à direita (x=%.2f)" % right_x)

	menu.open()
	(menu.get_node("%LeftHand") as Button).pressed.emit()
	_check(rod.hand == FishingRod.Hand.LEFT, "botão Canhoto muda a mão")
	_check((menu.get_node("%LeftHand") as Button).button_pressed and not (menu.get_node("%RightHand") as Button).button_pressed, "só Canhoto fica marcado")
	menu.close()
	for i: int in 30:
		await process_frame
	_check(is_equal_approx(model.position.x, -right_x), "canhoto: vara espelhada à esquerda (x=%.2f)" % model.position.x)
	_check(model.rotation.y > 0.0, "canhoto: vara inclinada para o outro lado")

	# Tranco: gira 45° para o lado oposto ao da boia; com a boia na frente, para o lado da mão.
	_check(FishingRod.yank_side_for(Vector3(6, -2, -10), 8.0, 1.0) == -1.0, "boia à direita: tranco para a esquerda")
	_check(FishingRod.yank_side_for(Vector3(-6, -2, -10), 8.0, -1.0) == 1.0, "boia à esquerda: tranco para a direita (mesmo canhoto)")
	_check(FishingRod.yank_side_for(Vector3(0.5, -2, -10), 8.0, 1.0) == 1.0, "boia na frente, destro: tranco para a direita")
	_check(FishingRod.yank_side_for(Vector3(0.5, -2, -10), 8.0, -1.0) == -1.0, "boia na frente, canhoto: tranco para a esquerda")
	var camera: Camera3D = player.get_node("Head/Camera3D")
	var bobber: Node3D = rod.get_node("Bobber")
	bobber.visible = true
	for hand: FishingRod.Hand in [FishingRod.Hand.LEFT, FishingRod.Hand.RIGHT]:
		rod.hand = hand
		for i: int in 60:  # espera a vara assentar do lado novo
			await process_frame
		var hand_name: String = "canhoto" if hand == FishingRod.Hand.LEFT else "destro"
		var hand_sign: float = rod.hand_side()
		bobber.global_position = camera.global_transform * Vector3(6, -2, -10)
		var right_line: Vector4 = await _yank_offset(rod, model)
		_check(right_line.x < -0.05 and absf(right_line.y - 45.0) < 4.0, "%s, boia à direita: gira 45° para a esquerda (giro %.0f°, lado %.2f m)" % [hand_name, right_line.y, right_line.x])
		bobber.global_position = camera.global_transform * Vector3(-6, -2, -10)
		var left_line: Vector4 = await _yank_offset(rod, model)
		_check(left_line.x > 0.05 and absf(left_line.y + 45.0) < 4.0, "%s, boia à esquerda: gira 45° para a direita (giro %.0f°, lado %.2f m)" % [hand_name, left_line.y, left_line.x])
		bobber.global_position = camera.global_transform * Vector3(0, -2, -10)
		var front: Vector4 = await _yank_offset(rod, model)
		_check(signf(front.x) == hand_sign and absf(front.y + 45.0 * hand_sign) < 4.0 and front.z > 15.0, "%s, boia na frente: gira 45° para o lado da mão e sobe (giro %.0f°, lado %.2f m, sobe %.0f°)" % [hand_name, front.y, front.x, front.z])
	bobber.visible = false

	print("%d falha(s)" % _failures.size())
	quit(1 if not _failures.is_empty() else 0)


func _test_difficulty_rules() -> void:
	var calm := FishSpecies.new()
	calm.strength = 0.0

	# Padrão: círculo não muda e o anel cai na mesma velocidade fora.
	var normal := ReelMinigame.new(calm, 0.0, RandomNumberGenerator.new())
	var r0: float = normal.target_radius
	_run_for(normal, 8.0, true)
	_check(is_equal_approx(normal.target_radius, r0), "Padrão: círculo não encolhe")
	_leave_and_measure(normal, 1.0)
	_check(absf(normal.hold_time - (8.0 - 1.0)) < 0.05, "Padrão: fora, o anel cai 1 s por segundo (%.2f)" % normal.hold_time)

	# Difícil: círculo encolhe até 45% em 6 s, e fora o anel cai 2x.
	var hard := ReelMinigame.new(calm, 0.0, RandomNumberGenerator.new(), ReelMinigame.Difficulty.HARD)
	var base: float = hard.target_radius
	_run_for(hard, 3.0, true)
	_check(hard.target_radius < base * 0.8 and hard.target_radius > base * ReelMinigame.HARD_MIN_RADIUS_FACTOR, "Difícil: círculo encolhendo na metade do tempo (%.0f%%)" % (hard.target_radius / base * 100.0))
	_run_for(hard, 4.0, true)
	_check(is_equal_approx(hard.target_radius, base * ReelMinigame.HARD_MIN_RADIUS_FACTOR), "Difícil: círculo para em 45%")
	var held: float = hard.hold_time
	_leave_and_measure(hard, 1.0)
	_check(absf(hard.hold_time - (held - 2.0)) < 0.05, "Difícil: fora, o anel cai 2 s por segundo (%.2f → %.2f)" % [held, hard.hold_time])
	hard.reticle = hard.target
	hard.move_reticle(Vector2.ZERO)
	_run_for(hard, 0.0, true)
	hard.hold_time = hard.hold_required
	hard.move_reticle(Vector2.ZERO)
	_check(hard.pull() and is_equal_approx(hard.target_radius, base), "Difícil: círculo novo volta ao tamanho cheio")

	# Difícil continua possível: jogador simulado pesca todas as espécies.
	for path: String in ["tainha", "robalo", "garoupa", "peixe_palido"]:
		var fish: FishSpecies = load("res://src/fishing/species/%s.tres" % path)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var game := ReelMinigame.new(fish, fish.weight_range_kg.y, rng, ReelMinigame.Difficulty.HARD)
		var result := ReelMinigame.Result.ONGOING
		var t: float = 0.0
		var ready_for: float = 0.0
		while result == ReelMinigame.Result.ONGOING and t < 240.0:
			game.move_reticle((game.target - game.reticle).limit_length(1.0 * DT))
			ready_for = ready_for + DT if game.is_ready else 0.0
			if ready_for >= 0.4:
				game.pull()
				ready_for = 0.0
			result = game.step(DT)
			t += DT
		_check(result == ReelMinigame.Result.CAUGHT, "Difícil: %s é pescável (%.1fs)" % [fish.display_name, t])


## Dispara um tranco e devolve o maior desvio em relação ao repouso:
## x = lado (m), y = giro (graus), z = subida (graus), w = para trás (m).
func _yank_offset(rod: FishingRod, model: Node3D) -> Vector4:
	var rest_position: Vector3 = model.position
	var rest_yaw: float = model.rotation.y
	var rest_pitch: float = model.rotation.x
	rod.start_yank()
	var best := Vector4.ZERO
	var until: int = Time.get_ticks_msec() + int(rod.yank_duration * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame
		var offset: Vector3 = model.position - rest_position
		var yaw: float = rad_to_deg(model.rotation.y - rest_yaw)
		if absf(offset.x) > absf(best.x):
			best.x = offset.x
		if absf(yaw) > absf(best.y):
			best.y = yaw
		best.z = maxf(best.z, rad_to_deg(model.rotation.x - rest_pitch))
		if absf(offset.z) > absf(best.w):
			best.w = offset.z
	# Espera a vara voltar ao repouso antes do próximo tranco.
	for i: int in 10:
		await process_frame
	return best


func _run_for(game: ReelMinigame, seconds: float, inside: bool) -> void:
	var t: float = 0.0
	while t < seconds:
		if inside:
			game.move_reticle(game.target - game.reticle)
		game.step(DT)
		t += DT


func _leave_and_measure(game: ReelMinigame, seconds: float) -> void:
	game.move_reticle(Vector2(ReelMinigame.ARENA * 2.0, 0.0) * signf(-game.target.x + 0.001))
	_run_for(game, seconds, false)


func _tap_pause() -> void:
	var down := InputEventAction.new()
	down.action = "pause"
	down.pressed = true
	Input.parse_input_event(down)
	await process_frame
	var up := InputEventAction.new()
	up.action = "pause"
	Input.parse_input_event(up)
	await process_frame


func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)
