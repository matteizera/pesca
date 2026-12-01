class_name DayCycle
extends Node
## Dias da história: etapas (objetivos) em ordem, luz e névoa de dia/noite e dormir na cama.
## O relógio não corre sozinho: cada etapa tem sua hora, e cumprir uma etapa faz o relógio
## andar (rápido, em `hours_per_second`) até a hora da próxima.

signal message(text: String)
signal sleep_started
signal day_started(day: int)
## Uma etapa foi cumprida (antes de passar para a próxima).
signal step_completed(step: DayObjective)
## Uma etapa ficou ativa (no começo do jogo, ao avançar e ao acordar). `step` é null depois da última.
signal step_started(step: DayObjective)

@export_group("Cena")
@export var environment: WorldEnvironment
@export var sun: DirectionalLight3D
@export var player: Player
@export var bed: Interactable
## Onde o jogador acorda (ao lado da cama).
@export var wake_point: Marker3D

@export_group("Tempo")
## Hora de acordar quando o dia não tem etapas.
@export var start_hour: float = 6.0
## Velocidade com que o relógio anda até a hora da próxima etapa.
@export var hours_per_second: float = 2.0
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
@export var day_fog_start: float = 4.0
@export var night_fog_start: float = 1.0
## Distância em que a neblina fica 100% opaca: de dia / de noite.
@export var day_fog_end: float = 25.0
@export var night_fog_end: float = 15.0
@export var day_ambient: Color = Color(0.45, 0.47, 0.5)
@export var night_ambient: Color = Color(0.07, 0.09, 0.15)
@export var day_light_energy: float = 0.8
@export var night_light_energy: float = 0.15
@export var sun_color: Color = Color(1.0, 0.95, 0.85)
@export var moon_color: Color = Color(0.55, 0.65, 0.9)
## Direção fixa do luar (graus).
@export var moon_rotation_degrees: Vector3 = Vector3(-40.0, 30.0, 0.0)

@export_group("História")
## Um `StoryDay` por dia, em ordem.
@export var days: Array[StoryDay] = []
## F9 cumpre a etapa atual (só em build de debug), para testar enquanto os eventos não existem.
@export var debug_skip_key: bool = true

var day: int = 1
var step_index: int = 0
var time_of_day: float
## Hora para onde o relógio está andando.
var target_hour: float
var fish_progress: int = 0
var is_sleeping: bool = false


func _ready() -> void:
	time_of_day = _day_start_hour()
	target_hour = time_of_day
	if bed != null:
		bed.interacted.connect(_on_bed_interacted)
	if player != null:
		player.rod.fish_caught.connect(_on_fish_caught)
	refresh_lighting()
	(func() -> void: step_started.emit(current_step())).call_deferred()


func _process(delta: float) -> void:
	if time_of_day < target_hour:
		time_of_day = minf(time_of_day + delta * hours_per_second, target_hour)
		refresh_lighting()


func _unhandled_input(event: InputEvent) -> void:
	if not debug_skip_key or not OS.is_debug_build():
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F9:
		skip_step()
		get_viewport().set_input_as_handled()


## Debug (F9 e menu de pausa): cumpre a etapa atual; se for a de dormir, dorme.
func skip_step() -> void:
	var step: DayObjective = current_step()
	if step == null or is_sleeping:
		return
	if step.kind == DayObjective.Kind.SLEEP:
		sleep()
	else:
		_complete_step()


## Debug e carregar jogo: vai direto para um dia/etapa, na hora da etapa, acordando ao lado da cama.
func go_to(new_day: int, new_step: int = 0) -> void:
	if is_sleeping:
		return
	day = clampi(new_day, 1, maxi(days.size(), 1))
	var story_day: StoryDay = current_day()
	step_index = clampi(new_step, 0, story_day.steps.size() if story_day != null else 0)
	fish_progress = 0
	var step: DayObjective = current_step()
	time_of_day = step.hour if step != null else _day_start_hour()
	target_hour = time_of_day
	if player != null:
		player.rod.put_away()
		if wake_point != null:
			player.teleport(wake_point.global_transform)
	refresh_lighting()
	day_started.emit(day)
	message.emit("Dia %d
%s" % [day, objective_text()])
	step_started.emit(step)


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


func current_day() -> StoryDay:
	return days[day - 1] if day - 1 < days.size() else null


func current_step() -> DayObjective:
	var story_day: StoryDay = current_day()
	if story_day == null or step_index >= story_day.steps.size():
		return null
	return story_day.steps[step_index]


func objective_text() -> String:
	var step: DayObjective = current_step()
	if step == null:
		return "Fim." if day >= days.size() else ""
	if step.kind == DayObjective.Kind.FISH and step.fish_required > 1:
		return "%s (%d/%d)" % [step.description, fish_progress, step.fish_required]
	return step.description


func can_sleep() -> bool:
	var step: DayObjective = current_step()
	return step != null and step.kind == DayObjective.Kind.SLEEP


## Algo da história aconteceu. Cumpre a etapa atual se ela espera por este evento.
## Devolve true se cumpriu.
func complete_event(event_id: StringName) -> bool:
	var step: DayObjective = current_step()
	if step == null or step.kind != DayObjective.Kind.EVENT or step.event_id != event_id:
		return false
	_complete_step()
	return true


func is_event_active(event_id: StringName) -> bool:
	var step: DayObjective = current_step()
	return step != null and step.kind == DayObjective.Kind.EVENT and step.event_id == event_id


## Dorme (ou apaga): escurece, passa para o dia seguinte e acorda na cama.
func sleep() -> void:
	if is_sleeping:
		return
	is_sleeping = true
	if player != null:
		player.rod.put_away()
	sleep_started.emit()
	await get_tree().create_timer(sleep_fade_seconds + sleep_black_seconds).timeout

	day += 1
	step_index = 0
	fish_progress = 0
	time_of_day = _day_start_hour()
	target_hour = time_of_day
	if player != null and wake_point != null:
		player.teleport(wake_point.global_transform)
	refresh_lighting()
	is_sleeping = false
	day_started.emit(day)
	message.emit("Dia %d\n%s" % [day, objective_text()])
	step_started.emit(current_step())


func refresh_lighting() -> void:
	var light: float = daylight_at(time_of_day)
	var twilight: float = 1.0 - absf(light * 2.0 - 1.0)
	var fog: Color = night_fog_color.lerp(day_fog_color, light).lerp(twilight_fog_color, twilight * 0.6)
	if environment != null:
		var env: Environment = environment.environment
		env.fog_light_color = fog
		env.background_color = fog
		env.fog_depth_begin = lerpf(night_fog_start, day_fog_start, light)
		env.fog_depth_end = lerpf(night_fog_end, day_fog_end, light)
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


func _day_start_hour() -> float:
	var story_day: StoryDay = current_day()
	if story_day == null or story_day.steps.is_empty():
		return start_hour
	return story_day.steps[0].hour


func _complete_step() -> void:
	var step: DayObjective = current_step()
	if step == null:
		return
	step_completed.emit(step)
	if step.ends_day:
		sleep()
		return
	step_index += 1
	fish_progress = 0
	var next: DayObjective = current_step()
	if next != null:
		target_hour = maxf(next.hour, time_of_day)
	message.emit(objective_text())
	step_started.emit(next)


func _on_bed_interacted(_player: Player) -> void:
	if is_sleeping:
		return
	if can_sleep():
		sleep()
	else:
		message.emit("Ainda não estou com sono.")


func _on_fish_caught(_species: FishSpecies, _weight_kg: float) -> void:
	var step: DayObjective = current_step()
	if step == null or step.kind != DayObjective.Kind.FISH:
		return
	fish_progress += 1
	if fish_progress >= step.fish_required:
		_complete_step()
