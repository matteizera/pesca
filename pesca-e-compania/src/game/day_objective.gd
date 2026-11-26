class_name DayObjective
extends Resource
## Objetivo de um dia. Cumprido quando o jogador pesca `fish_required` peixes
## (contando só depois de `after_hour`, se for >= 0).

@export_multiline var description: String
@export var fish_required: int = 1
## Hora a partir da qual as capturas contam (ex.: 19 = depois que escurece). -1 = qualquer hora.
@export var after_hour: float = -1.0
