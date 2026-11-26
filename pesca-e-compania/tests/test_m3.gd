extends SceneTree
## Valida o M3: relógio, luz dia/noite, farol à noite, dormir, desmaiar e objetivo do dia.
## Uso: <godot_console> --headless --path pesca-e-compania --script res://tests/test_m3.gd

var _failures: Array[String] = []
var _messages: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Node = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var cycle: DayCycle = main.get_node("DayCycle")
	var player := main.get_node("Player") as Player
	var env: Environment = (main.get_node("WorldEnvironment") as WorldEnvironment).environment
	var sun: DirectionalLight3D = main.get_node("Sun")
	var lamp_light: SpotLight3D = main.get_node("Island/Lighthouse/Lamp/Light")
	var bed: Interactable = main.get_node("Island/Cabin/Bed/Interactable")
	var hud: CanvasLayer = main.get_node("HUD")
	cycle.message.connect(func(m: String) -> void: _messages.append(m))
	cycle.sleep_fade_seconds = 0.1
	cycle.sleep_black_seconds = 0.05
	var fade: ColorRect = hud.get_node("Fade")
	var fade_at_new_day: Array[float] = []
	cycle.day_started.connect(func(_d: int) -> void: fade_at_new_day.append(fade.color.a))
	await process_frame
	await process_frame

	# Começo.
	_check(cycle.day == 1 and absf(cycle.time_of_day - 6.0) < 0.05, "começa no dia 1 às 06:00 (%s)" % cycle.clock_text())
	_check(cycle.objectives.size() == 3, "3 objetivos de dia")
	_check((hud.get_node("Clock") as Label).text.begins_with("Dia 1"), "HUD mostra o dia e a hora")
	_check((hud.get_node("Objective") as Label).text == "Pesque 2 peixes (0/2)", "HUD mostra o objetivo (veio '%s')" % (hud.get_node("Objective") as Label).text)

	# O tempo passa.
	cycle.real_seconds_per_game_hour = 0.5
	var before: float = cycle.time_of_day
	await create_timer(0.3).timeout
	_check(cycle.time_of_day - before > 0.4, "o relógio anda (%.2f h em 0,3 s)" % (cycle.time_of_day - before))
	cycle.real_seconds_per_game_hour = 100000.0

	# Luz: meio-dia x meia-noite.
	_check(is_equal_approx(cycle.daylight_at(12.0), 1.0) and is_zero_approx(cycle.daylight_at(0.0)), "dia claro ao meio-dia, escuro à meia-noite")
	_check(cycle.daylight_at(6.0) > 0.3 and cycle.daylight_at(6.0) < 0.7, "amanhecendo às 06:00 (%.2f)" % cycle.daylight_at(6.0))
	_set_time(cycle, 12.0)
	var noon := {fog = env.fog_density, bg = env.background_color.get_luminance(), sun = sun.light_energy, lamp = lamp_light.light_energy}
	_set_time(cycle, 23.5)
	var night := {fog = env.fog_density, bg = env.background_color.get_luminance(), sun = sun.light_energy, lamp = lamp_light.light_energy}
	_check(night.fog > noon.fog, "à noite a névoa fica mais densa (%.3f → %.3f)" % [noon.fog, night.fog])
	_check(night.bg < noon.bg * 0.5, "à noite o céu escurece")
	_check(night.sun < noon.sun * 0.5, "à noite a luz vira um luar fraco (%.2f → %.2f)" % [noon.sun, night.sun])
	_check(night.lamp > noon.lamp * 2.0, "à noite o farol brilha mais (%.1f → %.1f)" % [noon.lamp, night.lamp])
	_set_time(cycle, 19.0)
	_check(env.fog_light_color.r > env.fog_light_color.b, "no crepúsculo a névoa fica avermelhada")

	# Dormir de dia não dá.
	_set_time(cycle, 10.0)
	bed.interact(player)
	await create_timer(0.3).timeout
	_check(cycle.day == 1 and _messages.back() == "Ainda não estou com sono.", "de dia a cama não deixa dormir")

	# Objetivo: 2 peixes.
	var fish: FishSpecies = load("res://src/fishing/species/tainha.tres")
	player.rod.fish_caught.emit(fish, 1.0)
	_check(cycle.fish_progress == 1 and not cycle.is_objective_done(), "1 peixe conta no objetivo")
	player.rod.fish_caught.emit(fish, 1.0)
	_check(cycle.is_objective_done() and _messages.back().begins_with("Objetivo cumprido"), "2 peixes cumprem o objetivo do dia 1")

	# Dormir à noite: dia 2, 06:00, acorda na cama, objetivo novo.
	player.teleport(Transform3D(Basis.IDENTITY, Vector3(2, 1.05, 25)))
	player.rod.put_away()
	_set_time(cycle, 21.0)
	bed.interact(player)
	_check(cycle.is_sleeping, "à noite a cama faz dormir")
	await create_timer(0.4).timeout
	var wake: Vector3 = main.get_node("Island/Cabin/WakePoint").global_position
	_check(cycle.day == 2 and absf(cycle.time_of_day - 6.0) < 0.05, "acorda no dia 2 às 06:00 (%s)" % cycle.clock_text())
	_check(player.global_position.distance_to(wake) < 0.3, "acorda ao lado da cama")
	_check(cycle.current_objective().description == "Pesque 3 peixes" and cycle.fish_progress == 0, "dia 2 traz o objetivo seguinte")
	_check(_messages.back().begins_with("Dia 2"), "mensagem de novo dia")
	_check(fade_at_new_day.size() == 1 and fade_at_new_day[0] > 0.9, "a tela escurece ao dormir (alpha %s no novo dia)" % str(fade_at_new_day))
	_check(fade.color.a < 0.1, "e clareia ao acordar (alpha %.2f)" % fade.color.a)

	# Dormir sem cumprir: o mesmo objetivo continua.
	player.rod.fish_caught.emit(fish, 1.0)
	_set_time(cycle, 22.0)
	bed.interact(player)
	await create_timer(0.4).timeout
	_check(cycle.day == 3 and cycle.current_objective().description == "Pesque 3 peixes" and cycle.fish_progress == 1, "sem cumprir, o objetivo continua (e o progresso também)")

	# Desmaiar às 02:00, com a vara na água: guarda a vara e acorda no dia seguinte.
	player.teleport(Transform3D(Basis.IDENTITY, Vector3(2, 1.05, 25)))
	player.rod.hand = player.rod.hand  # só para garantir a pose
	_set_time(cycle, 25.99)
	cycle.real_seconds_per_game_hour = 0.5
	await create_timer(0.2).timeout
	cycle.real_seconds_per_game_hour = 100000.0
	await create_timer(0.4).timeout
	_check(cycle.day == 4 and _messages.has("Você desmaiou de cansaço."), "às 02:00 o jogador desmaia e passa o dia (dia %d)" % cycle.day)
	_check(player.global_position.distance_to(wake) < 0.3 and player.rod.state == FishingRod.State.HIDDEN, "desmaiado, acorda na cama com a vara guardada")

	# Objetivo depois que escurece (dia 3 de objetivos): capturas de dia não contam.
	cycle.objective_index = 2
	cycle.fish_progress = 0
	_set_time(cycle, 15.0)
	player.rod.fish_caught.emit(fish, 1.0)
	_check(cycle.fish_progress == 0, "objetivo noturno: peixe de dia não conta")
	_set_time(cycle, 20.0)
	player.rod.fish_caught.emit(fish, 1.0)
	_check(cycle.is_objective_done(), "objetivo noturno: peixe depois das 19:00 conta")

	# Depois do último objetivo.
	_set_time(cycle, 21.0)
	bed.interact(player)
	await create_timer(0.4).timeout
	_check(cycle.current_objective() == null and cycle.objective_text() == "Sem objetivo por enquanto.", "depois do último objetivo, sem objetivo")

	print("%d falha(s)" % _failures.size())
	quit(1 if not _failures.is_empty() else 0)


func _set_time(cycle: DayCycle, hour: float) -> void:
	cycle.time_of_day = hour
	cycle.refresh_lighting()


func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)
