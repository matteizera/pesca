extends SceneTree
## Valida os dias da história: etapas em ordem, relógio que só anda cumprindo etapas,
## luz dia/noite, farol à noite, dormir, apagar (ataque) e os 7 dias do roteiro.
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
	cycle.hours_per_second = 1000.0
	var fade: ColorRect = hud.get_node("Fade")
	var fade_at_new_day: Array[float] = []
	cycle.day_started.connect(func(_d: int) -> void: fade_at_new_day.append(fade.color.a))
	var fish: FishSpecies = load("res://src/fishing/species/tainha.tres")
	await process_frame
	await process_frame

	# Roteiro.
	_check(cycle.days.size() == 7, "7 dias de história")
	for i: int in cycle.days.size():
		var steps: Array[DayObjective] = cycle.days[i].steps
		var ok: bool = not steps.is_empty()
		var last_hour: float = -1.0
		for step: DayObjective in steps:
			ok = ok and step.hour >= last_hour and not step.description.is_empty()
			ok = ok and (step.kind != DayObjective.Kind.EVENT or step.event_id != &"")
			last_hour = step.hour
		_check(ok, "dia %d: etapas com texto, evento e horas em ordem" % (i + 1))

	# Começo.
	_check(cycle.day == 1 and absf(cycle.time_of_day - 8.0) < 0.05, "começa no dia 1 na hora da 1ª etapa (%s)" % cycle.clock_text())
	_check((hud.get_node("Clock") as Label).text.begins_with("Dia 1"), "HUD mostra o dia e a hora")
	_check((hud.get_node("Objective") as Label).text == "Pesque 2 peixes para o jantar (0/2)", "HUD mostra a etapa (veio '%s')" % (hud.get_node("Objective") as Label).text)

	# O relógio não anda sozinho.
	var before: float = cycle.time_of_day
	await create_timer(0.3).timeout
	_check(is_equal_approx(cycle.time_of_day, before), "o relógio fica parado sem cumprir etapas")

	# Luz: meio-dia x meia-noite.
	_check(is_equal_approx(cycle.daylight_at(12.0), 1.0) and is_zero_approx(cycle.daylight_at(0.0)), "dia claro ao meio-dia, escuro à meia-noite")
	_set_time(cycle, 12.0)
	var noon := {fog_start = env.fog_depth_begin, bg = env.background_color.get_luminance(), sun = sun.light_energy, lamp = lamp_light.light_energy}
	_set_time(cycle, 23.5)
	var night := {fog_start = env.fog_depth_begin, bg = env.background_color.get_luminance(), sun = sun.light_energy, lamp = lamp_light.light_energy}
	_check(night.fog_start < noon.fog_start, "à noite a névoa começa mais perto (%.1f m → %.1f m)" % [noon.fog_start, night.fog_start])
	_check(night.bg < noon.bg * 0.5, "à noite o céu escurece")
	_check(night.sun < noon.sun * 0.5, "à noite a luz vira um luar fraco (%.2f → %.2f)" % [noon.sun, night.sun])
	_check(night.lamp > noon.lamp * 2.0, "à noite o farol brilha mais (%.1f → %.1f)" % [noon.lamp, night.lamp])
	_set_time(cycle, 19.0)
	_check(env.fog_light_color.r > env.fog_light_color.b, "no crepúsculo a névoa fica avermelhada")
	_set_time(cycle, 8.0)

	# Cama fora da etapa de dormir.
	bed.interact(player)
	await create_timer(0.3).timeout
	_check(cycle.day == 1 and _messages.back() == "Ainda não estou com sono.", "a cama só deixa dormir na etapa de dormir")

	# Etapa de pesca.
	player.rod.fish_caught.emit(fish, 1.0)
	_check(cycle.fish_progress == 1 and cycle.step_index == 0, "1 peixe conta na etapa")
	player.rod.fish_caught.emit(fish, 1.0)
	_check(cycle.step_index == 1 and _messages.back() == "Conheça a vila abandonada", "2 peixes passam para a etapa seguinte")
	await process_frame
	await process_frame
	_check(absf(cycle.time_of_day - 15.0) < 0.05, "o relógio anda até a hora da etapa (%s)" % cycle.clock_text())
	player.rod.fish_caught.emit(fish, 1.0)
	_check(cycle.step_index == 1, "peixe não cumpre etapa de evento")

	# Etapa de evento.
	_check(not cycle.complete_event(&"barco_chegou"), "evento de outra etapa não conta")
	_check(cycle.is_event_active(&"vila_passos") and cycle.complete_event(&"vila_passos"), "o evento certo cumpre a etapa")
	await process_frame
	await process_frame
	_check(cycle.can_sleep() and cycle.time_of_day >= 19.9, "chega a etapa de dormir, à noite (%s)" % cycle.clock_text())

	# Dormir: dia 2, acorda na cama na hora da 1ª etapa.
	var fishing_spot: Marker3D = main.get_node("Island/Pier/FishingSpot")
	player.teleport(fishing_spot.global_transform)
	bed.interact(player)
	_check(cycle.is_sleeping, "na etapa de dormir a cama faz dormir")
	await create_timer(0.4).timeout
	var wake: Vector3 = main.get_node("Island/Cabin/WakePoint").global_position
	_check(cycle.day == 2 and cycle.step_index == 0 and absf(cycle.time_of_day - 7.0) < 0.05, "acorda no dia 2 na hora da 1ª etapa (%s)" % cycle.clock_text())
	_check(player.global_position.distance_to(wake) < 0.3, "acorda ao lado da cama")
	_check(_messages.back() == "Dia 2\nVá pescar no píer", "mensagem de novo dia com a etapa (veio '%s')" % _messages.back())
	_check(fade_at_new_day.size() == 1 and fade_at_new_day[0] > 0.9, "a tela escurece ao dormir (alpha %s no novo dia)" % str(fade_at_new_day))
	_check(fade.color.a < 0.1, "e clareia ao acordar (alpha %.2f)" % fade.color.a)

	# Etapa que termina o dia (ataque do polvo no dia 3): apaga e acorda no dia 4.
	cycle.day = 3
	cycle.step_index = 2
	player.rod._set_state(FishingRod.State.IDLE)
	_check(cycle.complete_event(&"polvo_farol"), "religar o farol cumpre a etapa")
	_check(cycle.is_sleeping, "o ataque apaga o jogador")
	await create_timer(0.4).timeout
	_check(cycle.day == 4 and cycle.step_index == 0, "acorda no dia seguinte (dia %d)" % cycle.day)
	_check(player.global_position.distance_to(wake) < 0.3 and player.rod.state == FishingRod.State.HIDDEN, "acorda na cama com a vara guardada")

	# Fim do roteiro.
	cycle.day = 7
	cycle.step_index = 0
	cycle.complete_event(&"barco_chegou")
	cycle.complete_event(&"carta_enviada")
	_check(cycle.current_step() == null and cycle.objective_text() == "Fim.", "depois da última etapa do dia 7: Fim.")

	print("%d falha(s)" % _failures.size())
	quit(1 if not _failures.is_empty() else 0)


func _set_time(cycle: DayCycle, hour: float) -> void:
	cycle.time_of_day = hour
	cycle.target_hour = hour
	cycle.refresh_lighting()


func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)
