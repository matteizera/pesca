class_name LighthouseLamp
extends Node3D
## Gira o facho do farol em torno do eixo Y. À noite a luz e o facho ficam mais fortes
## (o DayCycle chama `set_night_amount` em quem está no grupo "night_listeners").

@export var degrees_per_second: float = 30.0
@export var day_light_energy: float = 1.0
@export var night_light_energy: float = 6.0
@export var day_beam_alpha: float = 0.04
@export var night_beam_alpha: float = 0.22

## Desligado, o farol fica apagado (Dia 3 da história).
var powered: bool = true:
	set(value):
		powered = value
		_apply()

var _night: float = 0.0

@onready var _light: SpotLight3D = $Light
@onready var _beam_material: StandardMaterial3D = ($Beam as MeshInstance3D).mesh.surface_get_material(0)


func _ready() -> void:
	add_to_group("night_listeners")


func _process(delta: float) -> void:
	if powered:
		rotate_y(deg_to_rad(degrees_per_second) * delta)


## 0 = dia claro, 1 = noite.
func set_night_amount(night: float) -> void:
	_night = night
	_apply()


func _apply() -> void:
	if _light == null:
		return
	_light.light_energy = lerpf(day_light_energy, night_light_energy, _night) if powered else 0.0
	_beam_material.albedo_color.a = lerpf(day_beam_alpha, night_beam_alpha, _night) if powered else 0.0
