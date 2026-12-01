class_name FishSpecies
extends Resource
## Dados de uma espécie: como aparece no sorteio e como briga no minigame.

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
## Peso no sorteio da mordida (maior = mais comum).
@export var rarity_weight: float = 1.0
@export var weight_range_kg: Vector2 = Vector2(0.5, 2.0)
## Quanto o peixe puxa a linha (0 a 1).
@export_range(0.0, 1.0) var strength: float = 0.3
## Puxões por segundo.
@export var pull_frequency: float = 0.8
## Chance por segundo de um arranco forte.
@export_range(0.0, 1.0) var lunge_chance: float = 0.1
## Multiplica o tempo para recolher a linha.
@export var stamina: float = 1.0
## Se maior que 0, número fixo de etapas (puxões) da briga, ignorando `stamina`.
@export var reel_stages: int = 0
## Espécie "errada", ligada ao horror da história.
@export var is_anomaly: bool = false
