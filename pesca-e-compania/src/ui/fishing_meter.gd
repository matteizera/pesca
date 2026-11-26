extends Control
## Desenha a pesca na tela: barra de força do lançamento e, na briga,
## o círculo-alvo com o anel de tempo, a mira do jogador, a tensão da linha e o progresso.
## Ocupa a tela toda; a arena do minigame é um quadrado no centro.

const BAR_WIDTH: float = 80.0
const BAR_HEIGHT: float = 4.0
const BARS_FROM_BOTTOM: float = 72.0
const ARENA_SCREEN_FRACTION: float = 0.35
## Na briga as barras vão para o topo, longe do círculo.
const REEL_BARS_FROM_TOP: float = 8.0
const LABEL_SIZE: int = 12
const CLICK_TEXT: String = "CLIQUE"
const BG := Color(0.0, 0.0, 0.0, 0.6)
const FILL := Color(0.85, 0.85, 0.8, 1.0)
const DANGER := Color(0.6, 0.12, 0.1, 1.0)
const DIM := Color(0.85, 0.85, 0.8, 0.45)
const ALIGNED := Color(1.0, 0.75, 0.3, 1.0)
const PROGRESS := Color(0.35, 0.45, 0.5, 1.0)

var rod: FishingRod


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if rod == null:
		return
	var bar_x: float = (size.x - BAR_WIDTH) * 0.5
	var bar_y: float = size.y - BARS_FROM_BOTTOM
	match rod.state:
		FishingRod.State.CHARGING:
			_bar(Vector2(bar_x, bar_y), rod.cast_power, FILL)
		FishingRod.State.REELING:
			_draw_reel(rod.minigame, Vector2(bar_x, REEL_BARS_FROM_TOP))


func _draw_reel(game: ReelMinigame, bars: Vector2) -> void:
	var center: Vector2 = size * 0.5
	var px_per_unit: float = minf(size.x, size.y) * ARENA_SCREEN_FRACTION / ReelMinigame.ARENA

	# Alvo: círculo com um anel do tempo acumulado (enche dentro, esvazia fora).
	# Com o anel cheio e a mira dentro, aparece "CLIQUE" acima do círculo.
	var target: Vector2 = center + game.target * px_per_unit
	var radius_px: float = game.target_radius * px_per_unit
	draw_arc(target, radius_px, 0.0, TAU, 16, FILL if game.is_aligned else DIM, 1.0)
	var hold: float = clampf(game.hold_time / game.hold_required, 0.0, 1.0)
	if hold > 0.0:
		draw_arc(target, radius_px + 2.0, -PI * 0.5, -PI * 0.5 + TAU * hold, 24, ALIGNED if game.is_aligned else DIM, 2.0)
	if game.is_ready:
		var font: Font = get_theme_default_font()
		var text_width: float = font.get_string_size(CLICK_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE).x
		var baseline := Vector2(target.x - text_width * 0.5, target.y - radius_px - 4.0)
		draw_string_outline(font, baseline, CLICK_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE, 2, Color.BLACK)
		draw_string(font, baseline, CLICK_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE, ALIGNED)

	# Mira do jogador: uma cruz; treme nos arrancos do peixe.
	var reticle: Vector2 = (center + game.reticle * px_per_unit).round()
	var arm: float = 4.0
	var reticle_color: Color = DANGER if game.is_lunging else FILL
	draw_line(reticle + Vector2(-arm, 0), reticle + Vector2(arm + 1, 0), reticle_color)
	draw_line(reticle + Vector2(0, -arm), reticle + Vector2(0, arm + 1), reticle_color)

	# Tensão (vermelho = perigo) e progresso (um segmento por puxão).
	var danger_x: float = bars.x + BAR_WIDTH * ReelMinigame.DANGER_TENSION
	draw_rect(Rect2(danger_x, bars.y - 1.0, bars.x + BAR_WIDTH - danger_x, BAR_HEIGHT + 2.0), DANGER)
	_bar(bars, game.tension, DANGER if game.tension >= ReelMinigame.DANGER_TENSION else FILL)
	var segment: float = BAR_WIDTH / game.hits_required
	for i: int in game.hits_required:
		var rect := Rect2(bars.x + i * segment, bars.y + BAR_HEIGHT + 3.0, segment - 1.0, 2.0)
		draw_rect(rect, PROGRESS if i < game.hits else BG)


func _bar(origin: Vector2, value: float, color: Color) -> void:
	draw_rect(Rect2(origin, Vector2(BAR_WIDTH, BAR_HEIGHT)), BG)
	draw_rect(Rect2(origin, Vector2(BAR_WIDTH * clampf(value, 0.0, 1.0), BAR_HEIGHT)), color)
