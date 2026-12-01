extends AudioStreamPlayer
## Ambiente do bunker (e do labirinto embaixo dele) no Dia 6; entra e sai com fade.

@export var player: Node3D
@export var bunker: Node3D
@export var day_cycle: DayCycle
## Meia-largura e meio-comprimento (m) da área do bunker, no espaço local dele.
@export var half_size := Vector2(4.0, 7.0)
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
	var target := -80.0
	if day_cycle.day == 6 and _player_inside():
		target = max_volume_db
	volume_db = lerpf(volume_db, target, 1.0 - exp(-2.5 * delta))


func _player_inside() -> bool:
	var local := bunker.to_local(player.global_position)
	if local.y < -30.0:
		return true # labirinto embaixo do bunker
	return absf(local.x) <= half_size.x and absf(local.z) <= half_size.y and local.y > -3.0 and local.y < 6.0
