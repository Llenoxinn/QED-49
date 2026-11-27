class_name BoardState
extends RefCounted

const SIZE := 7
const TOTAL_CELLS := SIZE * SIZE
const DEFAULT_CHALLENGE_COOLDOWN := 3

const DEFAULT_CHALLENGE_POSITIONS: Array[Vector2i] = [
	Vector2i(1, 1), # B2
	Vector2i(2, 2), # C3
	Vector2i(3, 3), # D4
	Vector2i(4, 4), # E5
	Vector2i(5, 5), # F6
]

var cells: Array[int] = []
var challenge_cooldown_max: int = DEFAULT_CHALLENGE_COOLDOWN
var challenge_cooldowns: Dictionary = {} # Vector2i -> int (0 = charged)


static func generate(
	rng: RandomNumberGenerator,
	cooldown_turns: int = DEFAULT_CHALLENGE_COOLDOWN
) -> BoardState:
	var b := BoardState.new()
	b.challenge_cooldown_max = maxi(1, cooldown_turns)

	# 49 cells: 16 of each RPS symbol + 1 randomly picked bonus symbol = 17/16/16
	var pool: Array[int] = []
	for s in [DiceState.Symbol.ROCK, DiceState.Symbol.PAPER, DiceState.Symbol.SCISSORS]:
		for _i in range(16):
			pool.append(s)
	pool.append(rng.randi_range(0, 2))

	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := pool[i]
		pool[i] = pool[j]
		pool[j] = tmp

	b.cells.assign(pool)
	for pos in DEFAULT_CHALLENGE_POSITIONS:
		b.challenge_cooldowns[pos] = 0
	return b


func in_bounds(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.x < SIZE and pos.y >= 0 and pos.y < SIZE


func get_symbol(pos: Vector2i) -> int:
	assert(in_bounds(pos), "BoardState.get_symbol out of bounds: %s" % [pos])
	return cells[pos.y * SIZE + pos.x]


func set_symbol(pos: Vector2i, sym: int) -> void:
	assert(in_bounds(pos), "BoardState.set_symbol out of bounds: %s" % [pos])
	cells[pos.y * SIZE + pos.x] = sym


func is_challenge_cell(pos: Vector2i) -> bool:
	return challenge_cooldowns.has(pos)


func is_challenge_charged(pos: Vector2i) -> bool:
	return challenge_cooldowns.has(pos) and int(challenge_cooldowns[pos]) == 0


func get_challenge_cooldown(pos: Vector2i) -> int:
	if not challenge_cooldowns.has(pos):
		return -1
	return int(challenge_cooldowns[pos])


func trigger_challenge(pos: Vector2i) -> bool:
	if not is_challenge_charged(pos):
		return false
	challenge_cooldowns[pos] = challenge_cooldown_max
	return true


func tick_cooldowns() -> void:
	for pos in challenge_cooldowns.keys():
		var cd := int(challenge_cooldowns[pos])
		if cd > 0:
			challenge_cooldowns[pos] = cd - 1


func clone() -> BoardState:
	var copy := BoardState.new()
	copy.cells.assign(cells)
	copy.challenge_cooldown_max = challenge_cooldown_max
	for pos in challenge_cooldowns.keys():
		copy.challenge_cooldowns[pos] = int(challenge_cooldowns[pos])
	return copy
