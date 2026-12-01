extends SceneTree
## Uso: <godot_console> --headless --path pesca-e-compania --script res://tests/test_fog_spirits.gd

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main_scene := load("res://src/game/main.tscn") as PackedScene
	if main_scene == null:
		push_error("Não foi possível carregar a cena principal.")
		quit(1)
		return
	var main := main_scene.instantiate()
	root.add_child(main)
	if not await _test_fog_spirits(main) and _failures == 0:
		_failures += 1
	main.queue_free()
	await process_frame
	print("%d falha(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_fog_spirits(main: Node) -> bool:
	var cycle := main.get_node("DayCycle") as DayCycle
	var player := main.get_node("Player") as Player
	var camera := player.get_node("Head/Camera3D") as Camera3D
	var spirits := main.get_node_or_null("FogSpirits") as Node3D
	var environment := (main.get_node("WorldEnvironment") as WorldEnvironment).environment
	if not _check(spirits != null, "a cena principal inclui os espíritos da neblina"):
		return false
	var rng := spirits.get("_rng") as RandomNumberGenerator
	rng.seed = 42

	# Aplica as regras da cena real em um trecho plano, sem obstáculos da ilha.
	var arena_origin := Vector3(0.0, 80.0, 0.0)
	_add_obstacle(main, arena_origin - Vector3.UP * 0.5, Vector3(48.0, 1.0, 48.0))
	player.set_physics_process(false)
	player.teleport(Transform3D(Basis.IDENTITY, arena_origin + Vector3.UP * 0.05))

	_set_time(cycle, 12.0)
	await physics_frame
	await physics_frame
	_check(_fog_limits_visibility(environment, 25.0), "neblina diurna chega a 100% aos 25 metros")
	_check(_visible_pairs(spirits).is_empty(), "nenhum espírito durante o dia")

	var wall := _add_obstacle(main, arena_origin + Vector3(0.0, 2.0, -2.0), Vector3(16.0, 10.0, 0.25))
	await physics_frame
	_set_time(cycle, 19.0)
	await physics_frame
	await physics_frame
	_check(environment.fog_depth_end < 25.0, "no crepúsculo a neblina já fecha (%.1f m)" % environment.fog_depth_end)
	_check(_visible_pairs(spirits).is_empty(), "os olhos não aparecem através de uma parede próxima")
	wall.queue_free()
	await create_timer(0.4, false, true).timeout
	var night_pairs := _visible_pairs(spirits)
	if not _check(night_pairs.size() >= 1 and night_pairs.size() <= 10, "às 19h surgem de 1 a 10 pares de olhos"):
		return false
	_check(_pairs_are_in_view(night_pairs, camera), "cada espírito tem dois olhos voltados para a câmera além dos 15 metros, brilhando através da neblina")
	_set_time(cycle, 23.0)
	_check(_fog_limits_visibility(environment, 15.0), "neblina noturna chega a 100% aos 15 metros")

	var approached := night_pairs.front() as Node3D
	var towards_eyes := (approached.global_position - camera.global_position).normalized()
	var new_camera_origin := approached.global_position - towards_eyes * 14.5
	player.teleport(Transform3D(player.global_basis, player.global_position + new_camera_origin - camera.global_position))
	_check(camera.is_position_in_frustum(approached.global_position), "a aproximação mantém os olhos no campo de visão")
	await physics_frame
	await physics_frame
	_check(not approached.is_visible_in_tree(), "o espírito some quando o jogador se aproxima")
	await create_timer(3.7, false, true).timeout
	_check(not approached.is_visible_in_tree(), "a aproximação mantém o espírito ausente antes dos 4 segundos")
	await create_timer(0.5, false, true).timeout
	_check(approached.is_visible_in_tree() and _pairs_are_in_view([approached], camera), "após 4 segundos aparece um novo par à frente")

	player.rotate_y(PI)
	await physics_frame
	await physics_frame
	_check(_visible_pairs(spirits).is_empty(), "os espíritos somem ao sair do campo de visão")
	await create_timer(3.7, false, true).timeout
	_check(_visible_pairs(spirits).is_empty(), "os espíritos continuam ausentes antes dos 4 segundos")
	await create_timer(0.5, false, true).timeout
	var replacements := _visible_pairs(spirits)
	_check(replacements.size() == night_pairs.size() and _pairs_are_in_view(replacements, camera), "após 4 segundos novos olhos aparecem na direção do olhar")

	_set_time(cycle, 8.0)
	await physics_frame
	await physics_frame
	_check(_visible_pairs(spirits).is_empty(), "os espíritos somem ao amanhecer")
	var count_changed := false
	for _night in 6:
		_set_time(cycle, 19.0)
		await physics_frame
		await physics_frame
		var count := _visible_pairs(spirits).size()
		_set_time(cycle, 8.0)
		if count >= 1 and count <= 10 and count != night_pairs.size():
			count_changed = true
			break
	_check(count_changed, "a quantidade de pares de olhos muda entre noites")
	return true


func _add_obstacle(parent: Node, position: Vector3, size: Vector3) -> StaticBody3D:
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	var body := StaticBody3D.new()
	body.position = position
	body.add_child(collision)
	parent.add_child(body)
	return body


func _fog_limits_visibility(environment: Environment, expected_end: float) -> bool:
	return environment.fog_enabled and environment.fog_mode == Environment.FOG_MODE_DEPTH \
		and is_equal_approx(environment.fog_density, 1.0) and is_equal_approx(environment.fog_depth_end, expected_end)


func _visible_pairs(spirits: Node3D) -> Array[Node3D]:
	var visible_pairs: Array[Node3D] = []
	for child: Node in spirits.get_children():
		var pair := child as Node3D
		if pair != null and pair.is_visible_in_tree():
			visible_pairs.append(pair)
	return visible_pairs


func _pairs_are_in_view(pairs: Array[Node3D], camera: Camera3D) -> bool:
	for pair: Node3D in pairs:
		if pair.get_child_count() != 2:
			return false
		var direction_to_camera := pair.global_position.direction_to(camera.global_position)
		if (-pair.global_basis.z).dot(direction_to_camera) < 0.99:
			return false
		for child: Node in pair.get_children():
			var eye := child as MeshInstance3D
			if eye == null or not eye.is_visible_in_tree():
				return false
			if not camera.is_position_in_frustum(eye.global_position) or camera.global_position.distance_to(eye.global_position) <= 15.0:
				return false
			var material := (eye.mesh as SphereMesh).material as StandardMaterial3D
			if material == null or not material.disable_fog:
				return false
	return true


func _set_time(cycle: DayCycle, hour: float) -> void:
	cycle.time_of_day = hour
	cycle.target_hour = hour
	cycle.refresh_lighting()


func _check(condition: bool, label: String) -> bool:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures += 1
	return condition
