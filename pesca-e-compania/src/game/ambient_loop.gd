extends AudioStreamPlayer
## Som de fundo em loop, sempre tocando.


func _ready() -> void:
	var wav := (stream as AudioStreamWAV).duplicate() as AudioStreamWAV
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = int(wav.get_length() * wav.mix_rate)
	stream = wav
	SaveGame.ambient_volume() # garante que o barramento exista
	bus = SaveGame.AMBIENT_BUS
	play()
