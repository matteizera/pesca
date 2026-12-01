class_name ReelMinigame
extends RefCounted
## Briga com o peixe: o jogador arrasta a mira (mouse) até o círculo enquanto o peixe
## empurra a mira para longe. Com a mira dentro do círculo o tempo acumula (HOLD_SECONDS,
## igual para todos os peixes); fora ele volta na mesma velocidade e a tensão sobe. Com o tempo completo,
## clicar conta um puxão. Tensão cheia arrebenta a linha.
## Coordenadas em unidades da "arena": centro (0, 0), bordas em ±ARENA, y para baixo.
## Dificuldade HARD: o círculo encolhe com o tempo em cada etapa e, fora dele,
## o tempo acumulado cai mais rápido.

enum Result { ONGOING, CAUGHT, LINE_BROKE }
enum Difficulty { NORMAL, HARD }

const ARENA: float = 0.8
const BASE_TARGET_RADIUS: float = 0.24
const MIN_TARGET_JUMP: float = 0.5
const FISH_FORCE: float = 1.4
const WANDER_WEIGHT: float = 0.35
const LUNGE_DURATION: float = 0.5
const LUNGE_MULTIPLIER: float = 2.5
const TENSION_RISE: float = 0.22
const TENSION_FALL: float = 0.3
const EARLY_PULL_PENALTY: float = 0.25
const HIT_RELIEF: float = 0.2
const BASE_HITS: float = 4.0
## Tempo dentro do círculo antes de o clique valer (fixo, igual para todos os peixes).
const HOLD_SECONDS: float = 3.0
## Difícil: o círculo vai de 100% a HARD_MIN_RADIUS_FACTOR em HARD_SHRINK_SECONDS por etapa.
const HARD_MIN_RADIUS_FACTOR: float = 0.45
const HARD_SHRINK_SECONDS: float = 6.0
## Difícil: fora do círculo o tempo acumulado cai esta quantidade de vezes mais rápido.
const HARD_DRAIN_MULTIPLIER: float = 2.0
## Acima disto o HUD mostra perigo.
const DANGER_TENSION: float = 0.75

var species: FishSpecies
var difficulty: Difficulty
## Raio do círculo no começo de cada etapa; `target_radius` é o raio atual.
var base_target_radius: float
## Tempo desde que o círculo atual apareceu.
var stage_time: float = 0.0
var weight_kg: float
var hold_required: float
## Tempo acumulado no círculo atual (sobe dentro, desce fora na mesma velocidade).
var hold_time: float = 0.0
var reticle: Vector2 = Vector2.ZERO
var target: Vector2 = Vector2.ZERO
var target_radius: float
var tension: float = 0.0
var hits: int = 0
var hits_required: int
var is_aligned: bool = false
var is_lunging: bool = false
## 0 a 1, quanto do peixe já foi puxado.
var progress: float:
	get:
		return float(hits) / float(hits_required)
## A mira ficou dentro tempo suficiente: o clique vale.
var is_ready: bool:
	get:
		return is_aligned and hold_time >= hold_required

var _rng: RandomNumberGenerator
var _time: float = 0.0
var _wander_angle: float = 0.0
var _lunge_left: float = 0.0


func _init(fish: FishSpecies, fish_weight_kg: float, rng: RandomNumberGenerator,
		level: Difficulty = Difficulty.NORMAL) -> void:
	species = fish
	difficulty = level
	weight_kg = fish_weight_kg
	hold_required = HOLD_SECONDS
	_rng = rng
	hits_required = species.reel_stages if species.reel_stages > 0 else maxi(2, roundi(BASE_HITS * species.stamina))
	base_target_radius = BASE_TARGET_RADIUS * (1.2 - species.strength * 0.6)
	target_radius = base_target_radius
	_wander_angle = _rng.randf() * TAU
	_new_target()


## Desloca a mira (movimento do mouse já convertido para unidades da arena).
func move_reticle(offset: Vector2) -> void:
	reticle = (reticle + offset).clamp(Vector2(-ARENA, -ARENA), Vector2(ARENA, ARENA))
	is_aligned = reticle.distance_to(target) <= target_radius


func step(delta: float) -> Result:
	_time += delta
	stage_time += delta
	if difficulty == Difficulty.HARD:
		var shrink: float = clampf(stage_time / HARD_SHRINK_SECONDS, 0.0, 1.0)
		target_radius = base_target_radius * lerpf(1.0, HARD_MIN_RADIUS_FACTOR, shrink)
	_wander_angle += _rng.randf_range(-1.0, 1.0) * TAU * species.pull_frequency * delta

	if _lunge_left <= 0.0 and _rng.randf() < species.lunge_chance * delta:
		_lunge_left = LUNGE_DURATION
	is_lunging = _lunge_left > 0.0
	if is_lunging:
		_lunge_left -= delta

	# O peixe puxa a mira para longe do círculo, com um pouco de vai e vem.
	var away: Vector2 = reticle - target
	var dir: Vector2 = Vector2.from_angle(_wander_angle) if away.is_zero_approx() else away.normalized()
	dir = (dir * (1.0 - WANDER_WEIGHT) + Vector2.from_angle(_wander_angle) * WANDER_WEIGHT).normalized()
	var force: float = FISH_FORCE * species.strength * (0.6 + 0.4 * sin(_time * TAU * species.pull_frequency))
	if is_lunging:
		force *= LUNGE_MULTIPLIER
	move_reticle(dir * force * delta)

	if is_aligned:
		hold_time += delta
		tension -= TENSION_FALL * delta
	else:
		var drain: float = HARD_DRAIN_MULTIPLIER if difficulty == Difficulty.HARD else 1.0
		hold_time = maxf(hold_time - delta * drain, 0.0)
		tension += TENSION_RISE * (0.5 + species.strength) * delta
	tension = clampf(tension, 0.0, 1.0)

	if hits >= hits_required:
		return Result.CAUGHT
	if tension >= 1.0:
		return Result.LINE_BROKE
	return Result.ONGOING


## Clique durante a briga. Devolve true se foi um puxão certo.
## Antes de completar o tempo no círculo, ou fora dele, conta como erro.
func pull() -> bool:
	if is_ready:
		hits += 1
		tension = maxf(tension - HIT_RELIEF, 0.0)
		if hits < hits_required:
			_new_target()
		return true
	tension = minf(tension + EARLY_PULL_PENALTY, 1.0)
	return false


func _new_target() -> void:
	var candidate: Vector2 = target
	for i: int in 20:
		var limit: float = ARENA - base_target_radius
		candidate = Vector2(_rng.randf_range(-limit, limit), _rng.randf_range(-limit, limit))
		if candidate.distance_to(reticle) >= MIN_TARGET_JUMP:
			break
	target = candidate
	hold_time = 0.0
	stage_time = 0.0
	target_radius = base_target_radius
	is_aligned = reticle.distance_to(target) <= target_radius
