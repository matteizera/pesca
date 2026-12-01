class_name StoryDirector
extends Node
## Roda os eventos da história (`production/historia.md`) no mundo e avisa o `DayCycle`
## com `complete_event(id)` quando cada um acontece.
## O estado do mundo (itens, portas, farol, props) sai de (dia, etapa) em `_apply_state`,
## então funciona também quando a etapa é pulada com F9.

@export var day_cycle: DayCycle
@export var player: Player
@export var hud: Hud
@export var island: Node3D
@export var shark_species: FishSpecies
## Multiplica a duração das falas (os testes usam um valor pequeno).
@export var line_time_scale: float = 1.0
## Distância (m) que dispara os eventos de proximidade.
@export var village_trigger_distance: float = 16.0
## Os espíritos do caminho do farol: a que distância começam a perseguir (m), a velocidade (m/s)
## e a que distância do jogador somem em fade out.
@export var figure_chase_distance: float = 10.0
@export var figure_chase_speed: float = 4.0
@export var figure_fade_distance: float = 2.0
@export var pier_trigger_distance: float = 22.0
@export var keeper_trigger_distance: float = 9.0
## Velocidade do caseiro andando até o jogador na mira (m/s).
@export var keeper_speed: float = 0.45

const SHARK_SCENE := preload("res://src/story/shark/tubarao.tscn")
const SCARE_LIGHT_LAYER := 1 << 1
const SND_STEPS := preload("res://assets/audio/passos.wav")
## Um som por espírito do caminho do farol, em ordem fixa (do mais perto da vila ao farol).
const SND_SPIRITS: Array[AudioStream] = [
	preload("res://assets/audio/spirits/creepy-laugh.wav"),
	preload("res://assets/audio/spirits/scream_female_reverb.wav"),
	preload("res://assets/audio/spirits/ghost-horror-evil-laugh.mp3"),
]
const SND_CREAK := preload("res://assets/audio/rangido.wav")
const SND_SHOT := preload("res://assets/audio/tiro.wav")
const SND_SCARE := preload("res://assets/audio/susto.wav")
const SND_HORN := preload("res://assets/audio/buzina.wav")
const SND_LEAVES := preload("res://assets/audio/terror/whisperingleaves.wav")
const SND_TERROR: Array[AudioStream] = [
	preload("res://assets/audio/terror/behind-you-whisper.wav"),
	preload("res://assets/audio/terror/four_voices_whispering.wav"),
	preload("res://assets/audio/terror/ghost-whispers.wav"),
]

const MAZE_OFFSET := Vector3(0.0, -60.0, 0.0)
const DOOR_OPEN_DEGREES := -102.0

var has_lantern: bool = false
var has_gun: bool = false
var has_key: bool = false
## Mirando a arma no caseiro (Dia 6).
var is_aiming: bool = false
var ending: StringName = &""

var _built: bool = false
var _busy: bool = false
var _intro_done: bool = false
var _village_door_open: bool = false
var _boat_arrived: bool = false

var _camera: Camera3D
var _flashlight: SpotLight3D
var _village: Node3D
var _village_door: Node3D
var _cabin: Node3D
var _lamp: LighthouseLamp
var _lighthouse: Node3D
var _whispers: AudioStreamPlayer
var _terror_timer: Timer
var _lighthouse_door: Interactable
var _lighthouse_door_prompt: String
var _lighthouse_door_message: String
var _pier: Node3D
var _bunker: Node3D

var _shark: Node3D
var _shark_jaw: AnimationPlayer
var _shark_use: Interactable
var _lantern: Node3D
var _lantern_use: Interactable
var _gun: Node3D
var _gun_use: Interactable
var _hatch_use: Interactable
var _key: Node3D
var _key_use: Interactable
var _maze: Maze
var _maze_lantern: Node3D
var _maze_lantern_use: Interactable
var _keeper: Node3D
var _octopus: Node3D
var _octopus_body: StaticBody3D
var _boat: Node3D
var _boat_use: Interactable
var _figures: Array[Node3D] = []
var _scare: Node3D
var _end_layer: CanvasLayer
var _end_label: Label


func _ready() -> void:
	_camera = player.get_node("Head/Camera3D")
	_village = island.get_node("Village")
	_village_door = island.get_node("Village/AbandonedCottage/DoorHinge")
	_cabin = island.get_node("Cabin")
	_lighthouse = island.get_node("Lighthouse")
	_lamp = island.get_node("Lighthouse/Lamp")
	_lighthouse_door = island.get_node("Lighthouse/Door/Interactable")
	_lighthouse_door_prompt = _lighthouse_door.prompt
	_lighthouse_door_message = _lighthouse_door.message
	_pier = island.get_node("Pier")
	_bunker = island.get_node("Bunker")
	day_cycle.step_started.connect(_on_step_started)
	_lighthouse_door.interacted.connect(_on_lighthouse_door_used)
	player.rod.fish_caught.connect(_on_fish_caught)
	# Os props são apoiados no chão com raios: espera a física existir.
	await get_tree().physics_frame
	await get_tree().physics_frame
	_build()
	_built = true
	_on_step_started(day_cycle.current_step())


func _process(delta: float) -> void:
	if not _built or ending != &"":
		return
	var at: Vector3 = player.global_position
	if not _busy and day_cycle.is_event_active(&"vila_passos") and at.distance_to(_village_center()) < village_trigger_distance:
		_village_footsteps()
	if not _village_door_open and day_cycle.is_event_active(&"arma_pega") and at.distance_to(_village_door.global_position) < village_trigger_distance:
		_open_village_door()
	for figure: Node3D in _figures:
		if figure.visible:
			_update_figure(figure, at, delta)
	if not _busy and not _boat_arrived and day_cycle.is_event_active(&"barco_chegou") and at.distance_to(_pier.global_position) < pier_trigger_distance:
		_boat_arrives()
	if not _busy and not is_aiming and day_cycle.is_event_active(&"polvo_morto") and at.distance_to(_keeper.global_position) < keeper_trigger_distance:
		_start_confrontation()
	if is_aiming:
		_update_keeper(delta)
	if _octopus != null and _octopus.visible:
		_octopus.rotation.z = sin(Time.get_ticks_msec() * 0.003) * 0.35


func _unhandled_input(event: InputEvent) -> void:
	if is_aiming and event.is_action_pressed("cast"):
		get_viewport().set_input_as_handled()
		_shoot()
	elif event.is_action_pressed("lantern") and has_lantern and ending == &"":
		_flashlight.visible = not _flashlight.visible
		get_viewport().set_input_as_handled()


# --- Montagem ---------------------------------------------------------------

func _build() -> void:
	_flashlight = SpotLight3D.new()
	_flashlight.name = "Flashlight"
	_flashlight.spot_range = 20.0
	_flashlight.spot_angle = 26.0
	_flashlight.light_energy = 3.0
	_flashlight.light_color = Color(1.0, 0.92, 0.75)
	_flashlight.visible = false
	_camera.add_child(_flashlight)

	# Dia 2 e 4: tubarão na água, depois da ponta do píer.
	_shark = Node3D.new()
	_shark.name = "Shark"
	island.add_child(_shark)
	var shark_at: Vector3 = _pier.to_global(Vector3(0.0, 0.0, 17.6))
	_shark.global_position = Vector3(shark_at.x, -0.15, shark_at.z)
	_shark.look_at(Vector3(_pier.global_position.x, _shark.global_position.y, _pier.global_position.z), Vector3.UP, true)
	# Enquadra o rosto visto de cima, na ponta do píer.
	var shark_model := SHARK_SCENE.instantiate() as Node3D
	shark_model.position = Vector3(0.0, 0.30, -0.36)
	shark_model.rotation_degrees.x = -12.0
	_shark.add_child(shark_model)
	_shark_jaw = shark_model.get_node("AnimationPlayer")
	_shark_use = StoryProps.interactable("Entregar o peixe", 1.4)
	_shark.add_child(_shark_use)
	_shark_use.interacted.connect(_on_shark_used)

	# Dia 3: lanterna em cima do caixote da cabana.
	_lantern = StoryProps.lantern()
	_place_on_ground(_lantern, _cabin.to_global(Vector3(-2.78, 0.0, 1.98)))
	_lantern_use = StoryProps.interactable("Pegar lanterna", 0.4)
	_lantern.add_child(_lantern_use)
	_lantern_use.interacted.connect(_on_lantern_used)

	# Dia 4: arma e carta na mesa da casa abandonada.
	var table: Node3D = island.get_node("Village/AbandonedCottage/OldTable")
	_gun = StoryProps.gun_and_letter()
	_place_on_ground(_gun, table.global_position)
	_gun_use = StoryProps.interactable("Pegar a arma e a carta", 0.5)
	_gun.add_child(_gun_use)
	_gun_use.interacted.connect(_on_gun_used)

	# Dias 5 e 6: alçapão no meio do bunker e chave na passarela do mar.
	var hatch: Node3D = StoryProps.hatch()
	_place_on_ground(hatch, _bunker.to_global(Vector3(0.0, 0.0, -5.0)))
	_hatch_use = StoryProps.interactable("Alçapão", 0.8)
	hatch.add_child(_hatch_use)
	_hatch_use.interacted.connect(_on_hatch_used)
	_key = StoryProps.key()
	_place_on_ground(_key, (_bunker.get_node("SeaExit") as Node3D).global_position)
	_key_use = StoryProps.interactable("Pegar chave", 0.4)
	_key.add_child(_key_use)
	_key_use.interacted.connect(_on_key_used)

	# Dia 6: labirinto embaixo do bunker, lanterna no começo e o caseiro no fim.
	_maze = Maze.new()
	_maze.name = "Maze"
	island.add_child(_maze)
	_maze.global_position = _bunker.global_position + MAZE_OFFSET
	_maze_lantern = StoryProps.lantern()
	_maze.add_child(_maze_lantern)
	_maze_lantern.position = _maze.lantern_position
	_maze_lantern_use = StoryProps.interactable("Pegar lanterna", 0.5)
	_maze_lantern.add_child(_maze_lantern_use)
	_maze_lantern_use.interacted.connect(_on_maze_lantern_used)
	_keeper = StoryProps.keeper()
	_maze.add_child(_keeper)
	_keeper.position = _maze.end_position
	# O trecho final do corredor chega pelo -Z; o modelo do polvo olha para +Z.
	_keeper.rotation.y = PI
	var keeper_body := StaticBody3D.new()
	var keeper_shape := CollisionShape3D.new()
	var keeper_capsule := CapsuleShape3D.new()
	keeper_capsule.radius = 0.35
	keeper_capsule.height = 1.8
	keeper_shape.shape = keeper_capsule
	keeper_shape.position = Vector3(0, 0.9, 0)
	keeper_body.add_child(keeper_shape)
	_keeper.add_child(keeper_body)
	_octopus = StoryProps.octopus(0.7)
	_keeper.add_child(_octopus)
	_octopus.position = Vector3(0, 1.95, 0)
	_octopus_body = StaticBody3D.new()
	_octopus_body.name = "OctopusBody"
	var octo_shape := CollisionShape3D.new()
	var octo_sphere := SphereShape3D.new()
	octo_sphere.radius = 0.32
	octo_shape.shape = octo_sphere
	octo_shape.position = Vector3(0, 0.12, 0)
	_octopus_body.add_child(octo_shape)
	_octopus.add_child(_octopus_body)

	# Dia 7: barco de suprimentos.
	_boat = StoryProps.boat()
	island.add_child(_boat)
	_boat.global_basis = _pier.global_basis
	_boat_use = StoryProps.interactable("Entregar a carta", 1.6)
	_boat.add_child(_boat_use)
	_boat_use.position = Vector3(1.3, 1.0, 0.0)
	_boat_use.interacted.connect(_on_boat_used)
	_boat.global_position = _boat_dock_position()

	_end_layer = CanvasLayer.new()
	_end_layer.layer = 4
	_end_layer.visible = false
	add_child(_end_layer)
	_end_label = Label.new()
	_end_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_end_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_layer.add_child(_end_label)


# --- Estado por etapa --------------------------------------------------------

func _on_step_started(step: DayObjective) -> void:
	if not _built:
		return
	_clear_scare()
	_apply_state()
	var id: StringName = step.event_id if step != null else &""
	player.rod.forced_species = shark_species if id in [&"tubarao_fisgado", &"tubarao_arma"] else null
	if step == null and day_cycle.day >= day_cycle.days.size() and ending == &"":
		_show_ending(&"bom", "FIM\n\nO farol nunca mais apagou.")
	elif day_cycle.day == 1 and day_cycle.step_index == 0 and not _intro_done:
		_intro_done = true
		_say([
			"O barco te deixou na ilha esta manhã.",
			"O antigo caseiro sumiu sem deixar rastros. Agora o farol é seu.",
			"O barco volta em uma semana, com suprimentos e uma carta da família.",
		])


func _apply_state() -> void:
	var d: int = day_cycle.day
	var i: int = day_cycle.step_index
	has_lantern = (d == 3 and i >= 1) or d == 4 or d == 5 or (d == 6 and i >= 1) or d >= 7
	has_gun = (d == 4 and i >= 2) or d == 5 or d == 6
	has_key = d == 6
	if not has_lantern:
		_flashlight.visible = false

	_set_prop(_shark, _shark_use, d == 2 and i in [1, 2], d == 2 and i == 2)
	_set_prop(_lantern, _lantern_use, d == 3 and i == 0, d == 3 and i == 0)
	_set_prop(_gun, _gun_use, d < 4 or (d == 4 and i <= 1), d == 4 and i == 1 and _village_door_open)
	_set_prop(_key, _key_use, d == 5 and i == 1, d == 5 and i == 1)
	_set_prop(_maze_lantern, _maze_lantern_use, d == 6 and i == 0, d == 6 and i == 0)
	_set_prop(_boat, _boat_use, d == 7 and (i >= 1 or _boat_arrived), d == 7 and i == 1)
	_keeper.visible = d == 6
	_octopus.visible = d == 6

	if not (d == 4 and i == 1):
		_village_door_open = d > 4 or (d == 4 and i >= 2)
		_village_door.rotation_degrees.y = DOOR_OPEN_DEGREES if _village_door_open else 0.0

	var farol_off: bool = d == 3 and i == 2
	_lamp.powered = not farol_off
	_lighthouse_door.prompt = "Entrar no farol" if farol_off else _lighthouse_door_prompt
	_lighthouse_door.message = "" if farol_off else _lighthouse_door_message
	if farol_off and _figures.is_empty():
		_spawn_figures()
	elif not farol_off:
		_clear_figures()
	_set_whispers(farol_off and not _busy)

	if d == 6 and i == 0:
		_hatch_use.prompt = "Descer pelo alçapão"
	else:
		_hatch_use.prompt = "Alçapão"


## Debug (menu de pausa): dá um item da história. Vale até a próxima etapa, que recalcula os itens.
func debug_give(item: StringName) -> void:
	match item:
		&"lanterna":
			has_lantern = true
		&"arma":
			has_gun = true
		&"chave":
			has_key = true


## Mostra/esconde um prop e liga/desliga a interação dele.
func _set_prop(prop: Node3D, use: Interactable, visible: bool, usable: bool) -> void:
	prop.visible = visible
	use.collision_layer = 1 if visible and usable else 0


# --- Dia 1 -------------------------------------------------------------------

func _village_center() -> Vector3:
	return _village.to_global(Vector3(12.0, 0.0, 8.0))


func _village_footsteps() -> void:
	_busy = true
	var source := Node3D.new()
	island.add_child(source)
	var behind: Vector3 = player.global_basis.z * 7.0
	var side: Vector3 = player.global_basis.x * 6.0
	source.global_position = player.global_position + behind - side
	var sound := _play_at(SND_STEPS, source.global_position, source)
	var walk := create_tween()
	walk.tween_property(source, "global_position", player.global_position + behind + side, SND_STEPS.get_length())
	await _say(["...passos?", "Tem alguém aí?"])
	if is_instance_valid(sound) and sound.playing:
		await sound.finished
	source.queue_free()
	await _say(["Ninguém."])
	_busy = false
	day_cycle.complete_event(&"vila_passos")


# --- Dias 2 e 4: o tubarão ---------------------------------------------------

func _on_fish_caught(species: FishSpecies, _weight_kg: float) -> void:
	if species != shark_species or _busy:
		return
	if day_cycle.is_event_active(&"tubarao_fisgado"):
		_shark_first_talk()
	elif day_cycle.is_event_active(&"tubarao_arma"):
		_shark_gun_talk()


func _shark_first_talk() -> void:
	_busy = true
	_shark.visible = true
	_play_shark_bite()
	await _say([
		"O tubarão te encara. E fala.",
		"\"Calma. Não grite.\"",
		"\"Você tem sorte. De tudo que podia sair dessa água, eu sou o mais tranquilo.\"",
		"\"Eu trabalhava nesta ilha. Virei isto para não ser consumido.\"",
		"\"Tem um espírito aqui. Ele consome quem fica.\"",
		"\"O bunker guarda segredos. Muito bem escondidos.\"",
		"\"Me liberte um dia. E me traga um peixe: é o preço do que eu te contei.\"",
	])
	_busy = false
	day_cycle.complete_event(&"tubarao_fisgado")


func _on_shark_used(_player: Player) -> void:
	if _busy or not day_cycle.is_event_active(&"tubarao_pago"):
		return
	_busy = true
	_play_shark_bite()
	await _say(["Você joga o peixe. Ele engole de uma vez.", "\"Tome cuidado à noite.\""])
	_busy = false
	day_cycle.complete_event(&"tubarao_pago")


func _shark_gun_talk() -> void:
	_busy = true
	_shark.visible = true
	_play_shark_bite()
	await _say([
		"\"Sou eu de novo.\"",
		"\"Numa casa da vila tem uma arma escondida.\"",
		"\"Vou te ajudar. Mesmo que ele me pegue por isso.\"",
	])
	_shark.visible = false
	_busy = false
	day_cycle.complete_event(&"tubarao_arma")


func _play_shark_bite() -> void:
	_shark_jaw.stop()
	_shark_jaw.play(&"mordida")


# --- Dia 3: lanterna e farol ---------------------------------------------------

func _on_lantern_used(_player: Player) -> void:
	if day_cycle.complete_event(&"lanterna_pega"):
		_flashlight.visible = true
		_say(["Uma lanterna velha. Ainda funciona. [F] liga e desliga."])


func _spawn_figures() -> void:
	var from: Vector3 = _village_center()
	var to: Vector3 = _lighthouse.global_position
	var side: Vector3 = (to - from).cross(Vector3.UP).normalized()
	for k: int in 5:
		var t: float = (k + 1) / 6.0
		var at: Vector3 = from.lerp(to, t) + side * (7.0 if k % 2 == 0 else -7.0)
		var figure: Node3D = StoryProps.figure()
		_place_on_ground(figure, at, 120.0, 250.0)
		figure.look_at(Vector3(from.x, figure.global_position.y, from.z))
		_figures.append(figure)


## Caminho até o farol apagado (Dia 3): folhas sussurrando em loop de fundo e, de tempos em
## tempos, um som de terror sorteado. Tudo some ao entrar no farol.
func _set_whispers(active: bool) -> void:
	if active == (_whispers != null):
		return
	if not active:
		var fading := _whispers
		_whispers = null
		_terror_timer.queue_free()
		_terror_timer = null
		var tween := fading.create_tween()
		tween.tween_property(fading, "volume_db", -60.0, 1.0)
		tween.finished.connect(fading.queue_free)
		return
	var loop := SND_LEAVES.duplicate() as AudioStreamWAV
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_begin = 0
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	_whispers = AudioStreamPlayer.new()
	_whispers.stream = loop
	add_child(_whispers)
	_whispers.play()
	_terror_timer = Timer.new()
	_terror_timer.one_shot = true
	_terror_timer.timeout.connect(_play_random_terror)
	add_child(_terror_timer)
	_terror_timer.start(randf_range(3.0, 8.0))


func _play_random_terror() -> void:
	_play(SND_TERROR.pick_random())
	_terror_timer.start(randf_range(8.0, 20.0))


## Perto o bastante, o espírito vai até o jogador; ao chegar perto, some em fade out com um grito.
func _update_figure(figure: Node3D, at: Vector3, delta: float) -> void:
	var flat: Vector3 = at - figure.global_position
	flat.y = 0.0
	var dist: float = flat.length()
	if not figure.has_meta(&"chasing"):
		if dist >= figure_chase_distance:
			return
		figure.set_meta(&"chasing", true)
	var mesh := figure.find_child("Malha", true, false) as GeometryInstance3D
	if dist > figure_fade_distance:
		var step: Vector3 = flat / dist * minf(figure_chase_speed * delta, dist - figure_fade_distance)
		var target: Vector3 = figure.global_position + step
		var query := PhysicsRayQueryParameters3D.create(target + Vector3.UP * 1.5, target + Vector3.DOWN * 5.0)
		query.exclude = [player.get_rid()]
		var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			target.y = (hit.position as Vector3).y
		figure.global_position = target
		figure.look_at(Vector3(at.x, figure.global_position.y, at.z))
		return
	if figure.has_meta(&"fading"):
		return
	figure.set_meta(&"fading", true)
	_play_at(SND_SPIRITS[_figures.find(figure) % SND_SPIRITS.size()], figure.global_position)
	var tween := figure.create_tween()
	tween.tween_method(func(v: float) -> void: mesh.set_instance_shader_parameter(&"fade", v), 1.0, 0.0, 0.8)
	tween.tween_callback(func() -> void: figure.visible = false)


func _clear_figures() -> void:
	for figure: Node3D in _figures:
		figure.queue_free()
	_figures.clear()


## A porta do farol no Dia 3: entrar, ouvir algo, religar o farol e o polvo.
func _enter_lighthouse() -> void:
	_busy = true
	_set_whispers(false)
	player.rod.put_away()
	player.rod.locked = true
	hud.fade(1.0, 0.8)
	await _wait(0.8)
	_play(SND_STEPS)
	await _say(["Lá dentro, algo anda no escuro.", "Você sobe a escada e religa o farol."])
	_lamp.powered = true
	hud.fade(0.0, 0.6)
	await _say(["Você se vira para descer..."])
	await _jumpscare()
	player.rod.locked = false
	_busy = false
	day_cycle.complete_event(&"polvo_farol")


# --- Dia 4: a arma -------------------------------------------------------------

func _open_village_door() -> void:
	_village_door_open = true
	_play_at(SND_CREAK, _village_door.global_position)
	var swing := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	swing.tween_property(_village_door, "rotation_degrees:y", DOOR_OPEN_DEGREES, 1.5)
	_gun_use.collision_layer = 1
	_say(["A porta da casa abandonada se abriu sozinha."])


func _on_gun_used(_player: Player) -> void:
	if _busy or not day_cycle.is_event_active(&"arma_pega"):
		return
	_busy = true
	_gun.visible = false
	await _say(["Uma arma. Só uma bala.", "E uma carta: \"Me encontre no bunker e seja livre...\""])
	_busy = false
	day_cycle.complete_event(&"arma_pega")


# --- Dias 5 e 6: o bunker ---------------------------------------------------------

func _on_hatch_used(_player: Player) -> void:
	if _busy:
		return
	if day_cycle.is_event_active(&"bunker_porta"):
		_busy = true
		await _say(["Um alçapão. Trancado.", "Precisa de uma chave."])
		_busy = false
		day_cycle.complete_event(&"bunker_porta")
	elif day_cycle.day == 6 and has_key:
		_go_down()
	else:
		_say(["Trancado."])


func _on_key_used(_player: Player) -> void:
	if _busy or not day_cycle.is_event_active(&"polvo_bunker"):
		return
	_busy = true
	_key.visible = false
	_key_use.collision_layer = 0
	await _say(["A chave."])
	await _jumpscare()
	await _say([
		"Algo saiu da água e te agarrou.",
		"O tubarão se jogou contra ele.",
		"\"Vai! Agora!\"",
		"Ele foi consumido no seu lugar.",
		"Sua lanterna afundou.",
	])
	_busy = false
	day_cycle.complete_event(&"polvo_bunker")


func _go_down() -> void:
	_busy = true
	player.rod.put_away()
	hud.fade(1.0, 0.6)
	await _wait(0.6)
	var start: Vector3 = _maze.to_global(_maze.start_position) + Vector3(0, 0.1, 0)
	var facing: Vector3 = _maze.to_global(_maze.lantern_position) - _maze.to_global(_maze.start_position)
	player.teleport(Transform3D(Basis.looking_at(Vector3(facing.x, 0.0, facing.z)), start))
	hud.fade(0.0, 0.6)
	await _say(["Túneis. Escuro demais para ver o fim."])
	_busy = false


func _on_maze_lantern_used(_player: Player) -> void:
	if day_cycle.complete_event(&"lanterna_reencontrada"):
		_flashlight.visible = true
		_say(["Sua lanterna. Seca. Alguém a trouxe até aqui."])


func _start_confrontation() -> void:
	_busy = true
	player.rod.put_away()
	player.rod.locked = true
	await _say(["É o antigo caseiro.", "O polvo está agarrado na cabeça dele."])
	_say(["Uma bala. Mire no polvo e clique."])
	is_aiming = true
	_busy = false


func _update_keeper(delta: float) -> void:
	var to_player: Vector3 = player.global_position - _keeper.global_position
	to_player.y = 0.0
	if to_player.length() < 1.4:
		_resolve_shot(false)
		return
	_keeper.global_position += to_player.normalized() * keeper_speed * delta
	_keeper.look_at(Vector3(player.global_position.x, _keeper.global_position.y, player.global_position.z), Vector3.UP, true)


func _shoot() -> void:
	var from: Vector3 = _camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - _camera.global_basis.z * 60.0)
	query.exclude = [player.get_rid()]
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(query)
	_resolve_shot(not hit.is_empty() and hit.collider == _octopus_body)


func _resolve_shot(hit_octopus: bool) -> void:
	is_aiming = false
	_busy = true
	_play(SND_SHOT)
	if hit_octopus:
		var fall := create_tween()
		fall.tween_property(_octopus, "scale", Vector3.ONE * 0.05, 0.6)
		await _say([
			"O polvo se desfaz no chão.",
			"O caseiro respira. Está vivo.",
			"Da água, vozes. O tubarão. E outros. Livres.",
		])
		player.rod.locked = false
		_busy = false
		day_cycle.complete_event(&"polvo_morto")
	else:
		await _jumpscare()
		_show_ending(&"ruim", "Você foi possuído.\n\nUma semana depois, o barco trouxe outra pessoa para cuidar do farol.\n\nFIM")


# --- Dia 7: o barco --------------------------------------------------------------

func _boat_dock_position() -> Vector3:
	var at: Vector3 = _pier.to_global(Vector3(-3.8, 0.0, 12.0))
	return Vector3(at.x, 0.0, at.z)


func _boat_arrives() -> void:
	_busy = true
	_boat_arrived = true
	var dock: Vector3 = _boat_dock_position()
	var sea: Vector3 = _pier.to_global(Vector3(-3.8, 0.0, 70.0))
	_boat.global_position = Vector3(sea.x, 0.0, sea.z)
	_boat.visible = true
	_play_at(SND_HORN, _boat.global_position, _boat)
	var sail := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	sail.tween_property(_boat, "global_position", dock, 6.0 * line_time_scale)
	await _say(["O barco de suprimentos chegou."])
	await sail.finished
	await _say(["O antigo caseiro embarca. Ele não olha para trás."])
	_busy = false
	day_cycle.complete_event(&"barco_chegou")


func _on_boat_used(_player: Player) -> void:
	if _busy or not day_cycle.is_event_active(&"carta_enviada"):
		return
	_busy = true
	await _say([
		"Você entrega a carta:",
		"\"Está tudo bem com o trabalho.\"",
		"\"A ilha é calma. O farol nunca apaga.\"",
	])
	_busy = false
	day_cycle.complete_event(&"carta_enviada")


# --- Ajudantes -----------------------------------------------------------------

func _on_lighthouse_door_used(_player: Player) -> void:
	if not _busy and day_cycle.is_event_active(&"polvo_farol"):
		_enter_lighthouse()


## Falas em sequência no HUD; cada uma fica o tempo de ser lida.
func _say(lines: Array) -> void:
	for line: String in lines:
		var seconds: float = (1.6 + line.length() * 0.045) * line_time_scale
		hud.show_message(line, seconds)
		await _wait(seconds)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(maxf(seconds, 0.0)).timeout


func _jumpscare() -> void:
	_clear_scare()
	# Perto da câmera para o cenário não encobrir o susto em portas e corredores.
	_scare = StoryProps.octopus(0.19)
	_camera.add_child(_scare)
	_scare.position = Vector3(0.0, -0.015, -0.27)
	_scare.scale = Vector3.ONE * 0.2
	if not _flashlight.visible:
		# Mantém o rosto legível à noite sem iluminar o cenário.
		for geometry: GeometryInstance3D in _scare.find_children("*", "GeometryInstance3D", true, false):
			geometry.layers = SCARE_LIGHT_LAYER
		var fill := OmniLight3D.new()
		fill.position = Vector3(0.04, 0.08, 0.12)
		fill.omni_range = 0.48
		fill.light_energy = 0.30
		fill.light_cull_mask = SCARE_LIGHT_LAYER
		_scare.add_child(fill)
	_play(SND_SCARE)
	var grow := create_tween()
	grow.tween_property(_scare, "scale", Vector3.ONE, 0.12)
	await _wait(0.5)
	hud.fade(1.0, 0.15)
	await _wait(0.4)


func _clear_scare() -> void:
	if _scare != null:
		_scare.queue_free()
		_scare = null


func _show_ending(kind: StringName, text: String) -> void:
	ending = kind
	is_aiming = false
	player.rod.put_away()
	player.rod.locked = true
	hud.fade(1.0, 1.5)
	_end_label.text = text
	_end_layer.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Põe um prop na ilha, apoiado no que houver embaixo de `at`, procurando de `up` metros
## acima (abaixo do teto, nos interiores) até `down` metros abaixo.
func _place_on_ground(prop: Node3D, at: Vector3, up := 1.5, down := 30.0) -> void:
	island.add_child(prop)
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * up, at + Vector3.DOWN * down)
	query.exclude = [player.get_rid()]
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(query)
	prop.global_position = (hit.position as Vector3) if not hit.is_empty() else at


func _play(stream: AudioStream) -> AudioStreamPlayer:
	var sound := AudioStreamPlayer.new()
	sound.stream = stream
	add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()
	return sound


func _play_at(stream: AudioStream, at: Vector3, parent: Node3D = null) -> AudioStreamPlayer3D:
	var sound := AudioStreamPlayer3D.new()
	sound.stream = stream
	sound.unit_size = 8.0
	(parent if parent != null else island).add_child(sound)
	sound.global_position = at
	sound.finished.connect(sound.queue_free)
	sound.play()
	return sound
