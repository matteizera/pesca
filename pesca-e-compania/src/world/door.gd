extends Node3D
## Dobradiça de porta: gira em Y ao interagir com o Interactable filho.

@export var open_angle_degrees: float = 95.0
@export var swing_time: float = 0.6
@export var open_prompt: String = "Abrir porta"
@export var close_prompt: String = "Fechar porta"

@onready var _interactable: Interactable = $DoorBody/Interactable

var is_open: bool = false
var _tween: Tween


func _ready() -> void:
	_interactable.prompt = open_prompt
	_interactable.interacted.connect(_on_interacted)


func _on_interacted(_player: Player) -> void:
	is_open = not is_open
	_interactable.prompt = close_prompt if is_open else open_prompt
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "rotation:y", deg_to_rad(open_angle_degrees) if is_open else 0.0, swing_time)
