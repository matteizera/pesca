class_name Hud
extends CanvasLayer
## HUD mínimo: mira, texto do que está na mira, mensagens curtas, relógio/objetivo do dia
## e o escurecer da tela ao dormir.

@export var player: Player
@export var day_cycle: DayCycle
@export var message_duration: float = 2.5
## Mensagens que chegam com menos que isto de diferença aparecem juntas (uma por linha).
@export var message_merge_seconds: float = 0.2

@onready var _prompt: Label = $Prompt
@onready var _message: Label = $Message
@onready var _message_timer: Timer = $MessageTimer
@onready var _fishing_meter: Control = $FishingMeter
@onready var _crosshair: Control = $Crosshair
@onready var _clock: Label = $Clock
@onready var _objective: Label = $Objective
@onready var _fade: ColorRect = $Fade

var _last_message_msec: int = -100000
var _fade_tween: Tween


func _ready() -> void:
	_prompt.text = ""
	_message.text = ""
	_fade.color.a = 0.0
	_message_timer.timeout.connect(func() -> void: _message.text = "")
	if player != null:
		player.focus_changed.connect(_on_focus_changed)
		player.message_shown.connect(_on_message_shown)
		player.rod.message.connect(_on_message_shown)
		_fishing_meter.rod = player.rod
	if day_cycle != null:
		day_cycle.message.connect(_on_message_shown)
		day_cycle.sleep_started.connect(func() -> void: _fade_to(1.0, day_cycle.sleep_fade_seconds))
		day_cycle.day_started.connect(func(_day: int) -> void: _fade_to(0.0, day_cycle.sleep_fade_seconds))
	_clock.visible = day_cycle != null
	_objective.visible = day_cycle != null


func _process(_delta: float) -> void:
	# Na briga a mira do minigame substitui o ponto central.
	_crosshair.visible = player == null or player.rod.state != FishingRod.State.REELING
	if day_cycle != null:
		_clock.text = day_cycle.clock_text()
		_objective.text = day_cycle.objective_text()


func _on_focus_changed(prompt: String) -> void:
	_prompt.text = "[E] " + prompt if not prompt.is_empty() else ""


func _on_message_shown(text: String) -> void:
	var now: int = Time.get_ticks_msec()
	var merge: bool = not _message.text.is_empty() and now - _last_message_msec <= int(message_merge_seconds * 1000.0)
	_message.text = _message.text + "\n" + text if merge else text
	_last_message_msec = now
	_message_timer.start(message_duration)


## Mostra uma mensagem por um tempo definido (falas e cartas da história).
func show_message(text: String, seconds: float) -> void:
	_message.text = text
	_last_message_msec = Time.get_ticks_msec()
	_message_timer.start(seconds)


## Escurece (1) ou clareia (0) a tela.
func fade(alpha: float, seconds: float) -> void:
	_fade_to(alpha, seconds)


func _fade_to(alpha: float, seconds: float) -> void:
	if _fade_tween != null:
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade, "color:a", alpha, seconds)
