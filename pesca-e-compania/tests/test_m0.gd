extends SceneTree
## Valida o M0: Input Map, cena principal, jogador no chão e andando.
## Uso: <godot_console> --headless --path pesca-e-compania --script res://tests/test_m0.gd

const ACTIONS: Array[String] = [
	"move_forward", "move_back", "move_left", "move_right", "sprint",
	"interact", "cast", "toggle_rod", "journal", "pause",
]

var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for action: String in ACTIONS:
		_check(InputMap.has_action(action), "ação '%s' existe no Input Map" % action)

	var main_path: String = ProjectSettings.get_setting("application/run/main_scene", "")
	_check(main_path == "res://src/game/main.tscn", "cena principal é main.tscn")

	var packed: PackedScene = load(main_path)
	_check(packed != null, "main.tscn carrega")
	if packed == null:
		_finish()
		return
	var main: Node = packed.instantiate()
	root.add_child(main)

	var player := main.get_node_or_null("Player") as Player
	_check(player != null, "Player existe e usa player.gd")
	if player == null:
		_finish()
		return

	for i: int in 30:
		await physics_frame
	_check(player.is_on_floor(), "jogador pousa no chão")

	var start: Vector3 = player.global_position
	var forward := -player.global_basis.z
	var right := player.global_basis.x
	Input.action_press("move_forward")
	for i: int in 60:
		await physics_frame
	Input.action_release("move_forward")
	var moved: Vector3 = player.global_position - start
	_check(moved.dot(forward) > 1.0, "andar para frente move na direção da visão (%.2f m)" % moved.dot(forward))
	_check(absf(moved.dot(right)) < 0.05, "andar para frente não desvia para o lado")

	_finish()


func _check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures.append(label)


func _finish() -> void:
	print("%d falha(s)" % _failures.size())
	quit(1 if not _failures.is_empty() else 0)
