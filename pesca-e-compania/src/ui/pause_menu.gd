extends CanvasLayer
## Menu de pausa (Esc): pausa o jogo, solta o mouse e deixa escolher a dificuldade da pesca
## e a mão que segura a vara (destro/canhoto).

const DIFFICULTY_INFO: Dictionary = {
	ReelMinigame.Difficulty.NORMAL: "Como sempre foi.",
	ReelMinigame.Difficulty.HARD: "O círculo encolhe com o tempo e, fora dele, o anel esvazia 2x mais rápido.",
}

@export var player: Player

@onready var _normal: Button = %Normal
@onready var _hard: Button = %Hard
@onready var _info: Label = %Info
@onready var _right_hand: Button = %RightHand
@onready var _left_hand: Button = %LeftHand
@onready var _resume: Button = %Resume


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_normal.pressed.connect(set_difficulty.bind(ReelMinigame.Difficulty.NORMAL))
	_hard.pressed.connect(set_difficulty.bind(ReelMinigame.Difficulty.HARD))
	_right_hand.pressed.connect(set_hand.bind(FishingRod.Hand.RIGHT))
	_left_hand.pressed.connect(set_hand.bind(FishingRod.Hand.LEFT))
	_resume.pressed.connect(close)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if visible:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()


func open() -> void:
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh()
	_resume.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func set_difficulty(level: ReelMinigame.Difficulty) -> void:
	if player != null:
		player.rod.difficulty = level
	_refresh()


func set_hand(hand: FishingRod.Hand) -> void:
	if player != null:
		player.rod.hand = hand
	_refresh()


func _refresh() -> void:
	var hand: FishingRod.Hand = player.rod.hand if player != null else FishingRod.Hand.RIGHT
	_right_hand.button_pressed = hand == FishingRod.Hand.RIGHT
	_left_hand.button_pressed = hand == FishingRod.Hand.LEFT
	var level: ReelMinigame.Difficulty = player.rod.difficulty if player != null else ReelMinigame.Difficulty.NORMAL
	_normal.button_pressed = level == ReelMinigame.Difficulty.NORMAL
	_hard.button_pressed = level == ReelMinigame.Difficulty.HARD
	_info.text = DIFFICULTY_INFO[level]
