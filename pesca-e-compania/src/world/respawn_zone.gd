extends Area3D
## Se o jogador entrar (cair na água), volta para o ponto de respawn.

@export var respawn_point: Marker3D


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	var player := body as Player
	if player != null and respawn_point != null:
		player.teleport.call_deferred(respawn_point.global_transform)
