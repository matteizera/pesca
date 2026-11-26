class_name Interactable
extends Area3D
## Área que o jogador pode usar com "interact" quando está na mira.
## Quem precisa reagir escuta `interacted`; `message` (opcional) aparece no HUD.

signal interacted(player: Player)

@export var prompt: String = "Usar"
@export_multiline var message: String = ""


func interact(player: Player) -> void:
	interacted.emit(player)
