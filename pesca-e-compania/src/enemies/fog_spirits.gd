extends Node3D
## Aparições noturnas com posições fixas no mundo até sumirem.

const MAX_SPIRITS := 10
const NIGHT_THRESHOLD := 0.5
## Os espíritos só existem além desta distância (dentro da neblina); chegar a ela os faz sumir.
const VANISH_DISTANCE := 15.0
const MIN_SPAWN_DISTANCE := 16.0
const SPAWN_DISTANCE := Vector2(16.0, 24.0)
const WAVE_CLEARANCE := 0.25
const RESPAWN_SECONDS := 4.0
const RETRY_SECONDS := 0.25
const SPAWN_ATTEMPTS := 16

@export var player: Player
@export var water_surface: Node3D

var _rng := RandomNumberGenerator.new()
var _spirits: Array[Node3D] = []
var _respawn_in: Array[float] = []
var _night_count := 0
var _sight_ray := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	_sight_ray.collision_mask = player.collision_mask
	_sight_ray.exclude = [player.get_rid()]

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 0.15, 0.08)
	# Os olhos brilham através da neblina, que é opaca a partir de fog_depth_end.
	material.disable_fog = true
	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 0.13
	eye_mesh.height = 0.13
	eye_mesh.radial_segments = 8
	eye_mesh.rings = 4
	eye_mesh.material = material

	for index in MAX_SPIRITS:
		var spirit := Node3D.new()
		spirit.name = "Spirit%d" % (index + 1)
		for side: float in [-1.0, 1.0]:
			var eye := MeshInstance3D.new()
			eye.mesh = eye_mesh
			eye.position.x = side * 0.21
			eye.rotation.z = deg_to_rad(side * 12.0)
			eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			spirit.add_child(eye)
		spirit.hide()
		add_child(spirit)
		_spirits.append(spirit)
		_respawn_in.append(0.0)
	set_physics_process(_night_count > 0)


func set_night_amount(amount: float) -> void:
	var is_night := amount >= NIGHT_THRESHOLD
	if is_night == (_night_count > 0):
		return
	_night_count = _rng.randi_range(1, MAX_SPIRITS) if is_night else 0
	for spirit: Node3D in _spirits:
		spirit.hide()
	_respawn_in.fill(0.0)
	set_physics_process(is_night)


func _physics_process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var world := get_world_3d()
	var space := world.direct_space_state
	var origin := camera.global_position
	_sight_ray.from = origin

	for index in _night_count:
		var spirit := _spirits[index]
		if spirit.visible:
			var target := spirit.global_position
			var distance := origin.distance_to(target)
			_sight_ray.to = target
			if (distance <= VANISH_DISTANCE
					or not camera.is_position_in_frustum(target)
					or not space.intersect_ray(_sight_ray).is_empty()):
				spirit.hide()
				_respawn_in[index] = RESPAWN_SECONDS
			else:
				spirit.look_at(origin, camera.global_basis.y)
			continue

		_respawn_in[index] -= delta
		if _respawn_in[index] <= 0.0 and not _place_spirit(spirit, camera, space):
			_respawn_in[index] = RETRY_SECONDS


func _place_spirit(spirit: Node3D, camera: Camera3D, space: PhysicsDirectSpaceState3D) -> bool:
	var view := camera.get_viewport().get_visible_rect()
	var origin := camera.global_position
	var min_height := water_surface.global_position.y + WAVE_CLEARANCE
	for _attempt in SPAWN_ATTEMPTS:
		var sample := Vector2(_rng.randf_range(0.10, 0.90), _rng.randf_range(0.28, 0.70))
		var screen_point := view.position + view.size * sample
		var direction := camera.project_ray_normal(screen_point)
		var distance := _rng.randf_range(SPAWN_DISTANCE.x, SPAWN_DISTANCE.y)
		_sight_ray.to = origin + direction * distance
		var hit := space.intersect_ray(_sight_ray)
		if not hit.is_empty():
			distance = origin.distance_to(hit.position) - 0.4
		var target := origin + direction * distance
		if distance < MIN_SPAWN_DISTANCE or target.y < min_height:
			continue
		# Deixa espaço entre pares de olhos mesmo quando estão a distâncias diferentes.
		var overlaps := false
		for other: Node3D in _spirits:
			if other.visible and camera.unproject_position(other.global_position).distance_to(screen_point) < view.size.y * 0.055:
				overlaps = true
				break
		if overlaps:
			continue
		spirit.global_position = target
		spirit.look_at(origin, camera.global_basis.y)
		spirit.show()
		return true
	return false
