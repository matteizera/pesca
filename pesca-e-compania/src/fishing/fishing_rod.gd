class_name FishingRod
extends Node3D
## Vara de pesca em primeira pessoa (filha da câmera).
## Fluxo: equipar (toggle_rod) → segurar "cast" para carregar → soltar para lançar →
## esperar a mordida → apertar "cast" para fisgar → briga (`ReelMinigame`: mira + círculo + clique).

signal message(text: String)
signal fish_caught(species: FishSpecies, weight_kg: float)

enum State { HIDDEN, IDLE, CHARGING, CASTING, WAITING, BITE, REELING }
## Mão que segura a vara: define o lado da tela e para onde vai o tranco.
enum Hand { RIGHT, LEFT }

## Plugin DeformableMesh: a vara é uma malha deformável curvada por um StandardDeformer (Bend).
const DeformableMesh := preload("res://addons/deformablemesh/dm_deformable_mesh.gd")
const StdDeformer := preload("res://addons/deformablemesh/dm_std_deformer.gd")

@export var species_pool: Array[FishSpecies] = []
@export var min_cast_distance: float = 4.0
@export var max_cast_distance: float = 16.0
@export var charge_time: float = 1.2
@export var cast_flight_time: float = 0.7
@export var cast_arc_height: float = 3.0
@export var bite_delay_range: Vector2 = Vector2(3.0, 9.0)
@export var bite_window: float = 0.9
@export var nibble_chance_per_second: float = 0.6
@export var water_level: float = 0.0
## Unidades da arena por pixel de movimento do mouse durante a briga.
@export var reticle_sensitivity: float = 0.004
## Destro (vara à direita) ou canhoto (vara espelhada à esquerda). Escolhida no menu de pausa.
## Só muda o lado da tela; o lado do tranco segue a linha.
@export var hand: Hand = Hand.RIGHT:
	set(value):
		hand = value
		if is_node_ready():
			_apply_hand()
## Dificuldade da briga (escolhida no menu de pausa; vale a partir da próxima fisgada).
@export var difficulty: ReelMinigame.Difficulty = ReelMinigame.Difficulty.NORMAL
@export_group("Curvatura da vara")
## Curva quando o peixe morde.
@export var bend_bite_degrees: float = 15.0
## Curva na briga com tensão zero e com tensão cheia.
@export var bend_min_degrees: float = 25.0
@export var bend_max_degrees: float = 75.0
## Curva extra nos arrancos do peixe.
@export var bend_lunge_degrees: float = 15.0
## Tremor da ponta na briga (graus).
@export var bend_wobble_degrees: float = 4.0
## Quão rápido a vara acompanha a curva alvo.
@export var bend_speed: float = 8.0
@export_group("Briga")
## Quanto a vara gira (graus por unidade da arena) para apontar ao círculo de cada etapa.
@export var aim_yaw_degrees_per_unit: float = 30.0
@export var aim_pitch_degrees_per_unit: float = 25.0
@export var aim_speed: float = 4.0
## Fração do caminho até o jogador que a boia percorre ao fim da briga.
@export var bobber_reel_in_fraction: float = 0.9
## Quão rápido a boia desliza até a nova distância depois de cada puxão.
@export var bobber_reel_speed: float = 3.0
## Tranco a cada puxão certo: a vara sobe, curva muito e gira para um lado: o oposto ao da
## boia ou, com a boia na frente, o lado da mão que segura a vara.
@export var yank_duration: float = 0.55
@export var yank_pitch_degrees: float = 35.0
@export var yank_bend_degrees: float = 60.0
## Giro lateral do tranco.
@export var yank_side_degrees: float = 45.0
## Quanto a vara vai para o lado e para trás no tranco (metros).
@export var yank_side_offset: float = 0.08
@export var yank_pullback: float = 0.1
## Boia a menos que isto do centro da visão = na frente: o tranco vai para o lado da mão.
@export var yank_front_deadzone_degrees: float = 8.0
## Limite da curva somando tudo (acima disso a vara parece dar uma volta).
@export var bend_limit_degrees: float = 130.0

@onready var _model: Node3D = $Model
@onready var _tip: Marker3D = $Model/Tip
@onready var _pole: DeformableMesh = $Model/Pole
@onready var _bend: StdDeformer = $Model/Bend
@onready var _bobber: Node3D = $Bobber
@onready var _line: MeshInstance3D = $Line

var state: State = State.HIDDEN
## Se definido, a próxima mordida é desta espécie (peixes da história, como o tubarão).
var forced_species: FishSpecies
## Trava a vara guardada (cenas da história, mira da arma).
var locked: bool = false
var cast_power: float = 0.0
var minigame: ReelMinigame
var rng := RandomNumberGenerator.new()

var _timer: float = 0.0
var _nibble_left: float = 0.0
var _hooked: FishSpecies
var _hooked_weight: float
var _bobber_rest: Vector3
var _line_mesh := ImmediateMesh.new()
var _rest_pitch: float
var _rest_yaw: float
var _bobber_pull: float = 0.0
var _bend_heading: float = 0.0
var _pose_pitch: float
var _pose_yaw: float
var _rest_position: Vector3
## Pose da cena (destro); o canhoto é o espelho em X.
var _scene_rest_position: Vector3
var _scene_rest_yaw: float
## Tempo desde o último tranco (>= yank_duration = sem tranco).
var _yank_time: float = INF
## Lado do tranco atual: +1 direita, -1 esquerda.
var _yank_side: float = 1.0
var _bend_angle: float = 0.0
var _pole_length: float


func _ready() -> void:
	_line.mesh = _line_mesh
	_rest_pitch = _model.rotation.x
	_scene_rest_yaw = _model.rotation.y
	_scene_rest_position = _model.position
	_pose_pitch = _rest_pitch
	_apply_hand()
	_pose_yaw = _rest_yaw
	_pole_length = _pole.original_mesh.get_aabb().size.y
	var deformers: Array[DM_Deformer] = [_bend]
	_pole.deformers = deformers
	_set_state(State.HIDDEN)


func is_busy() -> bool:
	return state in [State.CASTING, State.WAITING, State.BITE, State.REELING]


func _process(delta: float) -> void:
	match state:
		State.HIDDEN:
			if Input.is_action_just_pressed("toggle_rod") and not locked:
				_set_state(State.IDLE)
		State.IDLE:
			if Input.is_action_just_pressed("toggle_rod"):
				_set_state(State.HIDDEN)
			elif Input.is_action_just_pressed("cast"):
				cast_power = 0.0
				_set_state(State.CHARGING)
		State.CHARGING:
			cast_power = minf(cast_power + delta / charge_time, 1.0)
			if not Input.is_action_pressed("cast"):
				_cast()
		State.WAITING:
			_timer -= delta
			if Input.is_action_just_pressed("cast"):
				message.emit("Você recolheu a linha.")
				_reset()
			elif _timer <= 0.0:
				_bite()
		State.BITE:
			_timer -= delta
			if Input.is_action_just_pressed("cast"):
				minigame = ReelMinigame.new(_hooked, _hooked_weight, rng, difficulty)
				_bobber_pull = 0.0
				message.emit("Segure a mira no círculo e clique!")
				_set_state(State.REELING)
			elif _timer <= 0.0:
				message.emit("Escapou.")
				_reset()
		State.REELING:
			_reel(delta)

	_update_model_pose(delta)
	_update_bend(delta)
	_update_bobber(delta)
	_draw_line()


func _unhandled_input(event: InputEvent) -> void:
	if state != State.REELING:
		return
	if event is InputEventMouseMotion:
		minigame.move_reticle((event as InputEventMouseMotion).screen_relative * reticle_sensitivity)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("cast"):
		if minigame.pull():
			start_yank()
		get_viewport().set_input_as_handled()


func _cast() -> void:
	var camera := get_viewport().get_camera_3d()
	var forward := -camera.global_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var target: Vector3 = camera.global_position + forward * lerpf(min_cast_distance, max_cast_distance, cast_power)
	var ground_y: float = _ground_height(target)
	var on_water: bool = is_nan(ground_y) or ground_y < water_level + 0.2
	target.y = water_level if on_water else ground_y

	var start: Vector3 = _tip.global_position
	_bobber.global_position = start
	_bobber.visible = true
	_set_state(State.CASTING)
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		_bobber.global_position = start.lerp(target, t) + Vector3.UP * sin(PI * t) * cast_arc_height,
		0.0, 1.0, cast_flight_time)
	tween.finished.connect(_on_landed.bind(on_water, target))


func _on_landed(on_water: bool, target: Vector3) -> void:
	if state != State.CASTING:
		return
	if not on_water:
		message.emit("A boia caiu em terra.")
		_reset()
		return
	_bobber_rest = target
	_timer = rng.randf_range(bite_delay_range.x, bite_delay_range.y)
	_set_state(State.WAITING)


func _bite() -> void:
	_hooked = _pick_species()
	_hooked_weight = rng.randf_range(_hooked.weight_range_kg.x, _hooked.weight_range_kg.y)
	_timer = bite_window
	message.emit("Fisgue!")
	_set_state(State.BITE)


func _reel(delta: float) -> void:
	match minigame.step(delta):
		ReelMinigame.Result.CAUGHT:
			message.emit("%s (%.1f kg)\n%s" % [_hooked.display_name, _hooked_weight, _hooked.description])
			fish_caught.emit(_hooked, _hooked_weight)
			_reset()
		ReelMinigame.Result.LINE_BROKE:
			message.emit("A linha arrebentou.")
			_reset()


func _pick_species() -> FishSpecies:
	if forced_species != null:
		return forced_species
	var total: float = 0.0
	for fish: FishSpecies in species_pool:
		total += fish.rarity_weight
	var roll: float = rng.randf() * total
	for fish: FishSpecies in species_pool:
		roll -= fish.rarity_weight
		if roll <= 0.0:
			return fish
	return species_pool.back()


func _ground_height(point: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 30.0, point + Vector3.DOWN * 10.0)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	return (hit.position as Vector3).y if not hit.is_empty() else NAN


func _reset() -> void:
	minigame = null
	_hooked = null
	_bobber.visible = false
	_set_state(State.IDLE)


## Cancela o que estiver acontecendo e guarda a vara (ex.: ao dormir).
func put_away() -> void:
	_reset()
	_set_state(State.HIDDEN)


func _set_state(new_state: State) -> void:
	state = new_state
	visible = state != State.HIDDEN


func _update_model_pose(delta: float) -> void:
	var target_pitch: float = _rest_pitch
	var target_yaw: float = _rest_yaw
	var speed: float = 12.0
	if state == State.CHARGING:
		target_pitch += deg_to_rad(40.0) * cast_power
	elif state == State.REELING:
		# A vara aponta para o círculo da etapa atual (x da arena = direita, y = baixo).
		target_pitch += deg_to_rad(10.0 + 15.0 * minigame.tension - minigame.target.y * aim_pitch_degrees_per_unit)
		target_yaw -= deg_to_rad(minigame.target.x * aim_yaw_degrees_per_unit)
		speed = aim_speed
	_pose_pitch = lerpf(_pose_pitch, target_pitch, minf(delta * speed, 1.0))
	_pose_yaw = lerp_angle(_pose_yaw, target_yaw, minf(delta * speed, 1.0))

	# Tranco por cima da pose: sobe rápido e volta devagar, girando 45° para o lado escolhido.
	_yank_time += delta
	var yank: float = yank_amount()
	_model.rotation.x = _pose_pitch + deg_to_rad(yank_pitch_degrees) * yank
	_model.rotation.y = _pose_yaw - deg_to_rad(yank_side_degrees) * _yank_side * yank
	_model.position = _rest_position + (Vector3.RIGHT * yank_side_offset * _yank_side + Vector3.BACK * yank_pullback) * yank


## Começa um tranco (chamado a cada puxão certo). O lado é decidido agora, pela boia.
func start_yank() -> void:
	_yank_time = 0.0
	# A vara é filha da câmera: o espaço local dela é o da visão (-Z = frente, +X = direita).
	var bobber_local: Vector3 = to_local(_bobber.global_position) if _bobber.visible else Vector3.FORWARD
	_yank_side = yank_side_for(bobber_local, yank_front_deadzone_degrees, hand_side())


## Lado do tranco (+1 direita, -1 esquerda) para uma boia em `local` (espaço da visão):
## o oposto ao da boia; com ela na frente (até `deadzone_deg` do centro), o lado da mão.
static func yank_side_for(local: Vector3, deadzone_deg: float, hand: float) -> float:
	var angle: float = atan2(local.x, -local.z)
	if absf(angle) < deg_to_rad(deadzone_deg):
		return hand
	return -signf(angle)


## +1 para destro (direita), -1 para canhoto (esquerda).
func hand_side() -> float:
	return 1.0 if hand == Hand.RIGHT else -1.0


func _apply_hand() -> void:
	var side: float = hand_side()
	_rest_position = Vector3(_scene_rest_position.x * side, _scene_rest_position.y, _scene_rest_position.z)
	_rest_yaw = _scene_rest_yaw * side


## 0 a 1: força do tranco agora (pico rápido no começo, volta suave).
func yank_amount() -> float:
	if _yank_time >= yank_duration:
		return 0.0
	var u: float = _yank_time / yank_duration
	const ATTACK: float = 0.15
	if u < ATTACK:
		return u / ATTACK
	return 1.0 - smoothstep(ATTACK, 1.0, u)


## Curva a vara (o plugin deforma a malha) e leva a ponta da linha junto.
func _update_bend(delta: float) -> void:
	var target: float = 0.0
	if state == State.BITE:
		target = bend_bite_degrees
	elif state == State.REELING:
		target = lerpf(bend_min_degrees, bend_max_degrees, minigame.tension)
		if minigame.is_lunging:
			target += bend_lunge_degrees
		target += sin(Time.get_ticks_msec() / 1000.0 * TAU * _hooked.pull_frequency) * bend_wobble_degrees
	_bend_angle = lerpf(_bend_angle, target, minf(delta * bend_speed, 1.0))

	# O Bend sempre curva para o -Z da haste; girar a haste no próprio eixo (Y)
	# aponta essa curva para o lado da boia.
	if _bobber.visible:
		var to_bobber: Vector3 = _model.to_local(_bobber.global_position)
		if Vector2(to_bobber.x, to_bobber.z).length() > 0.01:
			_bend_heading = lerp_angle(_bend_heading, bend_heading_towards(to_bobber), minf(delta * bend_speed, 1.0))
	_pole.rotation.y = _bend_heading

	var degrees: int = roundi(minf(_bend_angle + yank_bend_degrees * yank_amount(), bend_limit_degrees))
	if degrees != _bend.bending_angle:
		_bend.bending_angle = degrees
	var base: Vector3 = _pole.position + Vector3.DOWN * _pole_length * 0.5
	_tip.position = base + bent_tip_offset(degrees, _pole_length).rotated(Vector3.UP, _bend_heading)


## Giro da haste (em Y, espaço do Model) que faz o -Z dela apontar para `point`.
static func bend_heading_towards(point: Vector3) -> float:
	return atan2(-point.x, -point.z)


## Onde fica a ponta de uma vara de comprimento `length` curvada `degrees` graus pelo Bend
## (eixo principal Y, secundário Z), relativo à base. Mesma conta do dm_std_deformer.
static func bent_tip_offset(degrees: float, length: float) -> Vector3:
	var alpha: float = deg_to_rad(degrees)
	if absf(alpha) < 0.0001:
		return Vector3(0.0, length, 0.0)
	var radius: float = length / alpha
	return Vector3(0.0, radius * sin(alpha), radius * cos(alpha) - radius)


func _update_bobber(delta: float) -> void:
	var t: float = Time.get_ticks_msec() / 1000.0
	var bob: Vector3 = _bobber_rest + Vector3.UP * (0.06 + sin(t * 1.5) * 0.03)
	match state:
		State.WAITING:
			if _nibble_left <= 0.0 and rng.randf() < nibble_chance_per_second * delta:
				_nibble_left = 0.15
			if _nibble_left > 0.0:
				_nibble_left -= delta
				bob.y -= 0.06
			_bobber.global_position = bob
		State.BITE:
			_bobber.global_position = bob + Vector3.DOWN * 0.15
		State.REELING:
			# A cada puxão certo a boia desliza para mais perto do jogador.
			_bobber_pull = lerpf(_bobber_pull, minigame.progress, minf(delta * bobber_reel_speed, 1.0))
			var shore: Vector3 = _tip.global_position
			shore.y = bob.y
			var shake := Vector3(rng.randf_range(-1, 1), 0.0, rng.randf_range(-1, 1)) * 0.05 * minigame.tension
			_bobber.global_position = bob.lerp(shore, _bobber_pull * bobber_reel_in_fraction) + shake + Vector3.DOWN * 0.1


func _draw_line() -> void:
	_line_mesh.clear_surfaces()
	if not _bobber.visible:
		return
	var a: Vector3 = _tip.global_position
	var b: Vector3 = _bobber.global_position
	var tautness: float = minigame.tension if minigame != null else 0.2
	var sag: float = a.distance_to(b) * 0.03 * (1.0 - tautness)
	_line_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for i: int in 9:
		var f: float = i / 8.0
		_line_mesh.surface_add_vertex(a.lerp(b, f) + Vector3.DOWN * sag * sin(PI * f))
	_line_mesh.surface_end()
