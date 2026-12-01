class_name SaveGame
extends RefCounted
## Salva e carrega o jogo em `user://save.cfg`: dia, etapa e as opções (volume, dificuldade, mão).
## Salvar é pelo menu de pausa; o jogo carrega sozinho ao abrir (menos em headless, nos testes).

const PATH: String = "user://save.cfg"
const AMBIENT_BUS := &"Ambiente"


static func save(day_cycle: DayCycle, player: Player, path: String = PATH) -> Error:
	var file := ConfigFile.new()
	file.set_value("progresso", "dia", day_cycle.day)
	file.set_value("progresso", "etapa", day_cycle.step_index)
	file.set_value("opcoes", "volume", master_volume())
	file.set_value("opcoes", "volume_ambiente", ambient_volume())
	file.set_value("opcoes", "dificuldade", int(player.rod.difficulty))
	file.set_value("opcoes", "mao", int(player.rod.hand))
	return file.save(path)


## Devolve true se havia um jogo salvo.
static func load_into(day_cycle: DayCycle, player: Player, path: String = PATH) -> bool:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return false
	set_master_volume(file.get_value("opcoes", "volume", 1.0))
	set_ambient_volume(file.get_value("opcoes", "volume_ambiente", 1.0))
	player.rod.difficulty = file.get_value("opcoes", "dificuldade", ReelMinigame.Difficulty.NORMAL) as ReelMinigame.Difficulty
	player.rod.hand = file.get_value("opcoes", "mao", FishingRod.Hand.RIGHT) as FishingRod.Hand
	var day: int = file.get_value("progresso", "dia", 1)
	var step: int = file.get_value("progresso", "etapa", 0)
	if day != day_cycle.day or step != day_cycle.step_index:
		day_cycle.go_to(day, step)
	return true


## Volume geral (0 a 1).
static func master_volume() -> float:
	return db_to_linear(AudioServer.get_bus_volume_db(0))


static func set_master_volume(linear: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(clampf(linear, 0.0, 1.0)))
	AudioServer.set_bus_mute(0, linear <= 0.001)


## Barramento do vento e do static de fundo; criado na primeira consulta.
static func _ambient_bus() -> int:
	var index := AudioServer.get_bus_index(AMBIENT_BUS)
	if index == -1:
		AudioServer.add_bus()
		index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, AMBIENT_BUS)
		AudioServer.set_bus_send(index, &"Master")
	return index


## Volume dos sons de fundo (0 a 1).
static func ambient_volume() -> float:
	return db_to_linear(AudioServer.get_bus_volume_db(_ambient_bus()))


static func set_ambient_volume(linear: float) -> void:
	var index := _ambient_bus()
	AudioServer.set_bus_volume_db(index, linear_to_db(clampf(linear, 0.0, 1.0)))
	AudioServer.set_bus_mute(index, linear <= 0.001)
