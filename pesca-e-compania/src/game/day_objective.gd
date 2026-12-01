class_name DayObjective
extends Resource
## Uma etapa de um dia da história. Enquanto está ativa, o relógio fica em `hour`.
## Cumprir a etapa leva o dia para a seguinte (e o relógio anda até a hora dela).

enum Kind {
	## Pescar `fish_required` peixes.
	FISH,
	## Algo da história acontecer: quem dispara chama `DayCycle.complete_event(event_id)`.
	EVENT,
	## Dormir na cama.
	SLEEP,
}

@export_multiline var description: String
@export var kind: Kind = Kind.FISH
## Hora do relógio enquanto esta etapa está ativa (ex.: 20 = noite).
@export var hour: float = 8.0
@export var fish_required: int = 1
@export var event_id: StringName
## Ao cumprir, o jogador apaga e acorda no dia seguinte (ataques do polvo).
@export var ends_day: bool = false
