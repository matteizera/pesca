extends AudioStreamPlayer
## Vento em loop: forte na praia e some conforme o jogador se afasta da costa.

@export var player: Node3D
@export var terrain: Node
## Até esta distância da costa (m) o vento toca no volume cheio.
@export var full_distance := 8.0
## A partir desta distância da costa (m) o vento fica em silêncio.
@export var silent_distance := 70.0
@export var max_volume_db := -6.0


func _ready() -> void:
	var wav := (stream as AudioStreamWAV).duplicate() as AudioStreamWAV
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = int(wav.get_length() * wav.mix_rate)
	stream = wav
	SaveGame.ambient_volume() # garante que o barramento exista
	bus = SaveGame.AMBIENT_BUS
	volume_db = -80.0
	play()


func _process(delta: float) -> void:
	var position := Vector2(player.global_position.x, player.global_position.z)
	var shore: float = terrain.shore_distance(position)
	var level := 1.0 - smoothstep(full_distance, silent_distance, shore)
	var target := max_volume_db + linear_to_db(maxf(level, 0.0001))
	volume_db = lerpf(volume_db, maxf(target, -80.0), 1.0 - exp(-3.0 * delta))
