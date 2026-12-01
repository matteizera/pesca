extends CanvasLayer
## Menu de pausa (Esc): Continuar, Opções de jogo, Debug, Salvar e Sair.
## Opções: volume, dificuldade da pesca e mão da vara. Debug (só em build de debug): trocar o dia,
## ganhar itens e cumprir a etapa atual. Esc numa subpágina volta para a principal.

const DIFFICULTY_INFO: Dictionary = {
	ReelMinigame.Difficulty.NORMAL: "Como sempre foi.",
	ReelMinigame.Difficulty.HARD: "O círculo encolhe com o tempo e, fora dele, o anel esvazia 2x mais rápido.",
}

@export var player: Player
@export var day_cycle: DayCycle
@export var story: StoryDirector
## Peixe dado pelo botão "Peixe" do debug (conta para as etapas de pesca).
@export var debug_fish: FishSpecies

@onready var _main_page: Control = %MainPage
@onready var _options_page: Control = %OptionsPage
@onready var _debug_page: Control = %DebugPage
@onready var _resume: Button = %Resume
@onready var _status: Label = %Status
@onready var _volume: HSlider = %Volume
@onready var _volume_value: Label = %VolumeValue
@onready var _ambient: HSlider = %Ambient
@onready var _ambient_value: Label = %AmbientValue
@onready var _normal: Button = %Normal
@onready var _hard: Button = %Hard
@onready var _info: Label = %Info
@onready var _right_hand: Button = %RightHand
@onready var _left_hand: Button = %LeftHand
@onready var _days: HBoxContainer = %Days
@onready var _objective: Label = %Objective


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_resume.pressed.connect(close)
	(%Options as Button).pressed.connect(_show_page.bind(_options_page))
	(%Debug as Button).pressed.connect(_show_page.bind(_debug_page))
	(%Debug as Button).visible = OS.is_debug_build()
	(%Save as Button).pressed.connect(save_game)
	(%Quit as Button).pressed.connect(get_tree().quit)
	(%OptionsBack as Button).pressed.connect(_show_page.bind(_main_page))
	(%DebugBack as Button).pressed.connect(_show_page.bind(_main_page))

	_volume.value_changed.connect(set_volume)
	_ambient.value_changed.connect(set_ambient_volume)
	_normal.pressed.connect(set_difficulty.bind(ReelMinigame.Difficulty.NORMAL))
	_hard.pressed.connect(set_difficulty.bind(ReelMinigame.Difficulty.HARD))
	_right_hand.pressed.connect(set_hand.bind(FishingRod.Hand.RIGHT))
	_left_hand.pressed.connect(set_hand.bind(FishingRod.Hand.LEFT))

	var day_count: int = day_cycle.days.size() if day_cycle != null else 0
	for d: int in range(1, day_count + 1):
		var button := Button.new()
		button.text = str(d)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(debug_go_to_day.bind(d))
		_days.add_child(button)
	(%Lantern as Button).pressed.connect(debug_give.bind(&"lanterna"))
	(%Gun as Button).pressed.connect(debug_give.bind(&"arma"))
	(%Key as Button).pressed.connect(debug_give.bind(&"chave"))
	(%Fish as Button).pressed.connect(debug_give.bind(&"peixe"))
	(%CompleteStep as Button).pressed.connect(debug_complete_step)

	# Carrega o jogo salvo ao abrir (os testes rodam headless e sempre começam do zero).
	if DisplayServer.get_name() != "headless" and day_cycle != null and player != null:
		SaveGame.load_into.call_deferred(day_cycle, player)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if not visible:
			open()
		elif not _main_page.visible:
			_show_page(_main_page)
		else:
			close()
		get_viewport().set_input_as_handled()


func open() -> void:
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_status.text = ""
	_show_page(_main_page)


func close() -> void:
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func save_game() -> void:
	var ok: bool = day_cycle != null and player != null and SaveGame.save(day_cycle, player) == OK
	_status.text = "Jogo salvo." if ok else "Não deu para salvar."


func set_volume(linear: float) -> void:
	SaveGame.set_master_volume(linear)
	_refresh()


func set_ambient_volume(linear: float) -> void:
	SaveGame.set_ambient_volume(linear)
	_refresh()


func set_difficulty(level: ReelMinigame.Difficulty) -> void:
	if player != null:
		player.rod.difficulty = level
	_refresh()


func set_hand(hand: FishingRod.Hand) -> void:
	if player != null:
		player.rod.hand = hand
	_refresh()


func debug_go_to_day(d: int) -> void:
	if day_cycle != null:
		day_cycle.go_to(d)
	_refresh()


func debug_complete_step() -> void:
	if day_cycle != null:
		day_cycle.skip_step()
	_refresh()


## Itens da história (lanterna, arma, chave) ou um peixe pescado.
func debug_give(item: StringName) -> void:
	if item == &"peixe":
		if player != null and debug_fish != null:
			player.rod.fish_caught.emit(debug_fish, debug_fish.weight_range_kg.x)
			_status.text = "Pescou: %s." % debug_fish.display_name
	elif story != null:
		story.debug_give(item)
		_status.text = "Ganhou: %s." % item
	_refresh()


func _show_page(page: Control) -> void:
	for p: Control in [_main_page, _options_page, _debug_page]:
		p.visible = p == page
	_refresh()
	var first: Button = {_main_page: _resume, _options_page: _normal, _debug_page: %CompleteStep}[page]
	first.grab_focus.call_deferred()


func _refresh() -> void:
	var volume: float = SaveGame.master_volume()
	_volume.set_value_no_signal(volume)
	_volume_value.text = "%d%%" % roundi(volume * 100.0)
	var ambient: float = SaveGame.ambient_volume()
	_ambient.set_value_no_signal(ambient)
	_ambient_value.text = "%d%%" % roundi(ambient * 100.0)
	var hand: FishingRod.Hand = player.rod.hand if player != null else FishingRod.Hand.RIGHT
	_right_hand.button_pressed = hand == FishingRod.Hand.RIGHT
	_left_hand.button_pressed = hand == FishingRod.Hand.LEFT
	var level: ReelMinigame.Difficulty = player.rod.difficulty if player != null else ReelMinigame.Difficulty.NORMAL
	_normal.button_pressed = level == ReelMinigame.Difficulty.NORMAL
	_hard.button_pressed = level == ReelMinigame.Difficulty.HARD
	_info.text = DIFFICULTY_INFO[level]
	if day_cycle != null:
		_objective.text = "Dia %d, etapa %d: %s" % [day_cycle.day, day_cycle.step_index + 1, day_cycle.objective_text()]
