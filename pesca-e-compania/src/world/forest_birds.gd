extends AudioStreamPlayer
## Pássaros de dia: mais fortes quanto mais longe da praia; somem à noite.

@export var player: Node3D
@export var terrain: Node
@export var day_cycle: DayCycle
## Até esta distância da costa (m) não se ouve nada; a partir de `full_distance` é volume cheio.
@export var silent_distance := 15.0
@export var full_distance := 70.0
@export var max_volume_db := -6.0


func _ready() -> void:
	var mp3 := (stream as AudioStreamMP3).duplicate() as AudioStreamMP3
	mp3.loop = true
	stream = mp3
	SaveGame.ambient_volume() # garante que o barramento exista
	bus = SaveGame.AMBIENT_BUS
	volume_db = -80.0
	play()


func _process(delta: float) -> void:
	var shore: float = terrain.shore_distance(Vector2(player.global_position.x, player.global_position.z))
	var level := smoothstep(silent_distance, full_distance, shore) * day_cycle.daylight_at(day_cycle.clock_hour())
	var target := max_volume_db + linear_to_db(maxf(level, 0.0001))
	volume_db = lerpf(volume_db, maxf(target, -80.0), 1.0 - exp(-3.0 * delta))
