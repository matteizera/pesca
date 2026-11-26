class_name DayCycle
extends Node
## Dias do jogo: relógio, luz e névoa de dia/noite, dormir na cama e o objetivo de cada dia.
## `time_of_day` vai de `start_hour` (06:00) até `pass_out_hour` (26 = 02:00 do dia seguinte).

signal message(text: String)
signal sleep_started
signal day_started(day: int)

@export_group("Cena")
@export var environment: WorldEnvironment
@export var sun: DirectionalLight3D
@export var player: Player
@export var bed: Interactable
## Onde o jogador acorda (ao lado da cama).
@export var wake_point: Marker3D

@export_group("Tempo")
@export var start_hour: float = 6.0
@export var real_seconds_per_game_hour: float = 30.0
## A partir desta hora a cama deixa dormir.
@export var sleep_from_hour: float = 18.0
## Acordado até esta hora, o jogador desmaia (26 = 02:00).
@export var pass_out_hour: float = 26.0
@export var sleep_fade_seconds: float = 1.2
## Tempo com a tela toda preta antes de começar o dia seguinte.
@export var sleep_black_seconds: float = 0.6

@export_group("Luz")
## Amanhecer e anoitecer: (começo, fim) em horas.
@export var dawn: Vector2 = Vector2(5.0, 7.0)
@export var dusk: Vector2 = Vector2(18.0, 20.0)
@export var day_fog_color: Color = Color(0.32, 0.35, 0.38)
@export var twilight_fog_color: Color = Color(0.45, 0.32, 0.3)
@export var night_fog_color: Color = Color(0.03, 0.04, 0.07)
@export var day_fog_density: float = 0.04
@export var night_fog_density: float = 0.07
@export var day_ambient: Color = Color(0.45, 0.47, 0.5)
@export var night_ambient: Color = Color(0.07, 0.09, 0.15)
@export var day_light_energy: float = 0.8
@export var night_light_energy: float = 0.15
@export var sun_color: Color = Color(1.0, 0.95, 0.85)
@export var moon_color: Color = Color(0.55, 0.65, 0.9)
## Direção fixa do luar (graus).
@export var moon_rotation_degrees: Vector3 = Vector3(-40.0, 30.0, 0.0)

@export_group("Dias")
@export var objectives: Array[DayObjective] = []

var day: int = 1
var time_of_day: float
var objective_index: int = 0
var fish_progress: int = 0
var is_sleeping: bool = false


func _ready() -> void:
	time_of_day = start_hour
	if bed != null:
		bed.interacted.connect(_on_bed_interacted)
	if player != null:
		player.rod.fish_caught.connect(_on_fish_caught)
	refresh_lighting()


func _process(delta: float) -> void:
	if is_sleeping:
		return
	time_of_day += delta / real_seconds_per_game_hour
	if time_of_day >= pass_out_hour:
		message.emit("Você desmaiou de cansaço.")
		sleep()
	refresh_lighting()


## Hora do relógio (0 a 24).
func clock_hour() -> float:
	return fposmod(time_of_day, 24.0)


func clock_text() -> String:
	var hour: float = clock_hour()
	return "Dia %d  %02d:%02d" % [day, int(hour), int(fmod(hour, 1.0) * 60.0)]


## 1 = dia claro, 0 = noite.
func daylight_at(hour: float) -> float:
	var h: float = fposmod(hour, 24.0)
	return smoothstep(dawn.x, dawn.y, h) * (1.0 - smoothstep(dusk.x, dusk.y, h))


func current_objective() -> DayObjective:
	return objectives[objective_index] if objective_index < objectives.size() else null


func is_objective_done() -> bool:
	var objective: DayObjective = current_objective()
	return objective == null or fish_progress >= objective.fish_required


func objective_text() -> String:
	var objective: DayObjective = current_objective()
	if objective == null:
		return "Sem objetivo por enquanto."
	if is_objective_done():
		return "%s (feito)" % objective.description
	return "%s (%d/%d)" % [objective.description, fish_progress, objective.fish_required]


func can_sleep() -> bool:
	return time_of_day >= sleep_from_hour


## Dorme: escurece, passa para o dia seguinte às `start_hour` e acorda na cama.
## Se o objetivo foi cumprido, o próximo dia traz o objetivo seguinte.
func sleep() -> void:
	if is_sleeping:
		return
	is_sleeping = true
	if player != null:
		player.rod.put_away()
	sleep_started.emit()
	await get_tree().create_timer(sleep_fade_seconds + sleep_black_seconds).timeout

	if current_objective() != null and is_objective_done():
		objective_index += 1
		fish_progress = 0
	day += 1
	time_of_day = start_hour
	if player != null and wake_point != null:
		player.teleport(wake_point.global_transform)
	refresh_lighting()
	is_sleeping = false
	day_started.emit(day)
	message.emit("Dia %d\n%s" % [day, objective_text()])


func refresh_lighting() -> void:
	var light: float = daylight_at(time_of_day)
	var twilight: float = 1.0 - absf(light * 2.0 - 1.0)
	var fog: Color = night_fog_color.lerp(day_fog_color, light).lerp(twilight_fog_color, twilight * 0.6)
	if environment != null:
		var env: Environment = environment.environment
		env.fog_light_color = fog
		env.background_color = fog
		env.fog_density = lerpf(night_fog_density, day_fog_density, light)
		env.ambient_light_color = night_ambient.lerp(day_ambient, light)
	if sun != null:
		# De dia a luz segue o sol (nasce a leste, se põe a oeste); de noite, um luar fixo.
		var arc: float = clampf(inverse_lerp(dawn.x, dusk.y, clock_hour()), 0.0, 1.0)
		var sun_basis := Basis.from_euler(Vector3(deg_to_rad(-(5.0 + sin(arc * PI) * 60.0)), deg_to_rad(lerpf(-100.0, 100.0, arc)), 0.0))
		var moon_basis := Basis.from_euler(moon_rotation_degrees * (PI / 180.0))
		sun.basis = moon_basis.slerp(sun_basis, light).orthonormalized()
		sun.light_color = moon_color.lerp(sun_color, light)
		sun.light_energy = lerpf(night_light_energy, day_light_energy, light)
	get_tree().call_group("night_listeners", "set_night_amount", 1.0 - light)


func _on_bed_interacted(_player: Player) -> void:
	if is_sleeping:
		return
	if can_sleep():
		sleep()
	else:
		message.emit("Ainda não estou com sono.")


func _on_fish_caught(_species: FishSpecies, _weight_kg: float) -> void:
	var objective: DayObjective = current_objective()
	if objective == null or is_objective_done():
		return
	if objective.after_hour >= 0.0 and time_of_day < objective.after_hour:
		return
	fish_progress += 1
	if is_objective_done():
		message.emit("Objetivo cumprido. Durma quando anoitecer.")
