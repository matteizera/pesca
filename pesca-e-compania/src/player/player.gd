class_name Player
extends CharacterBody3D
## Controlador em primeira pessoa: andar, correr, olhar com o mouse e interagir.

signal focus_changed(prompt: String)
signal message_shown(text: String)

@export var walk_speed: float = 2.5
@export var sprint_speed: float = 4.0
@export var acceleration: float = 10.0
@export var mouse_sensitivity: float = 0.0025
@export var max_pitch_degrees: float = 85.0
@export var spawn_point: Marker3D

@onready var _head: Node3D = $Head
@onready var _interact_ray: RayCast3D = $Head/Camera3D/InteractRay
@onready var rod: FishingRod = $Head/Camera3D/FishingRod

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _focused: Interactable = null


func _ready() -> void:
	if spawn_point != null:
		teleport(spawn_point.global_transform)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_interact_ray.add_exception(self)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if rod.state == FishingRod.State.REELING:
			return  # Na briga o mouse move a mira, não a câmera.
		# screen_relative ignora a escala do viewport de baixa resolução.
		var look: Vector2 = (event as InputEventMouseMotion).screen_relative * mouse_sensitivity
		rotate_y(-look.x)
		_head.rotation.x = clampf(_head.rotation.x - look.y, -deg_to_rad(max_pitch_degrees), deg_to_rad(max_pitch_degrees))
	elif event.is_action_pressed("interact") and _focused != null:
		_focused.interact(self)
		if not _focused.message.is_empty():
			message_shown.emit(_focused.message)
		focus_changed.emit(_focused.prompt)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta

	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if rod.is_busy():
		input_dir = Vector2.ZERO  # Parado enquanto a linha está na água.
	var direction: Vector3 = (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var speed: float = sprint_speed if Input.is_action_pressed("sprint") else walk_speed
	var horizontal := Vector2(velocity.x, velocity.z).move_toward(Vector2(direction.x, direction.z) * speed, acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.y

	move_and_slide()
	_update_focus()


## Coloca o jogador num ponto, parado (usado no respawn).
func teleport(target: Transform3D) -> void:
	global_transform = target
	velocity = Vector3.ZERO


func _update_focus() -> void:
	var hit := _interact_ray.get_collider() as Node
	var target := hit as Interactable
	if target == null and hit != null:
		# O raio pode bater no corpo do objeto antes da área; vale o Interactable filho.
		target = hit.get_node_or_null("Interactable") as Interactable
	if target == _focused:
		return
	_focused = target
	focus_changed.emit(_focused.prompt if _focused != null else "")
