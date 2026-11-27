class_name DiceState
extends RefCounted

enum Symbol {
	ROCK = 0,
	PAPER = 1,
	SCISSORS = 2,
}

const DIR_NORTH := Vector2i(0, -1)
const DIR_SOUTH := Vector2i(0, 1)
const DIR_WEST := Vector2i(-1, 0)
const DIR_EAST := Vector2i(1, 0)

var top: int = Symbol.ROCK
var bottom: int = Symbol.ROCK
var north: int = Symbol.PAPER
var south: int = Symbol.PAPER
var east: int = Symbol.SCISSORS
var west: int = Symbol.SCISSORS


static func from_faces(
	p_top: int,
	p_bottom: int,
	p_north: int,
	p_south: int,
	p_east: int,
	p_west: int
) -> DiceState:
	var d := DiceState.new()
	d.top = p_top
	d.bottom = p_bottom
	d.north = p_north
	d.south = p_south
	d.east = p_east
	d.west = p_west
	return d


static func generate_random_net(rng: RandomNumberGenerator) -> DiceState:
	var pool: Array[int] = [
		Symbol.ROCK, Symbol.ROCK,
		Symbol.PAPER, Symbol.PAPER,
		Symbol.SCISSORS, Symbol.SCISSORS,
	]
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	return from_faces(pool[0], pool[1], pool[2], pool[3], pool[4], pool[5])


static func rps_outcome(attacker: int, defender: int) -> int:
	if attacker == defender:
		return 0
	if (
		(attacker == Symbol.ROCK and defender == Symbol.SCISSORS)
		or (attacker == Symbol.SCISSORS and defender == Symbol.PAPER)
		or (attacker == Symbol.PAPER and defender == Symbol.ROCK)
	):
		return 1
	return -1


static func symbol_name(sym: int) -> String:
	match sym:
		Symbol.ROCK:
			return "Rock"
		Symbol.PAPER:
			return "Paper"
		Symbol.SCISSORS:
			return "Scissors"
		_:
			return "Unknown"


func clone() -> DiceState:
	return from_faces(top, bottom, north, south, east, west)


func equals(other: DiceState) -> bool:
	if other == null:
		return false
	return (
		top == other.top
		and bottom == other.bottom
		and north == other.north
		and south == other.south
		and east == other.east
		and west == other.west
	)


func is_valid_distribution() -> bool:
	var counts := [0, 0, 0]
	for face in [top, bottom, north, south, east, west]:
		if face < 0 or face > 2:
			return false
		counts[face] += 1
	return counts[0] == 2 and counts[1] == 2 and counts[2] == 2


func roll_in_place(dir: Vector2i) -> void:
	var tmp := top
	if dir == DIR_NORTH:
		# top -> north -> bottom -> south -> top (east/west invariant)
		top = south
		south = bottom
		bottom = north
		north = tmp
	elif dir == DIR_SOUTH:
		# top -> south -> bottom -> north -> top (east/west invariant)
		top = north
		north = bottom
		bottom = south
		south = tmp
	elif dir == DIR_EAST:
		# top -> east -> bottom -> west -> top (north/south invariant)
		top = west
		west = bottom
		bottom = east
		east = tmp
	elif dir == DIR_WEST:
		# top -> west -> bottom -> east -> top (north/south invariant)
		top = east
		east = bottom
		bottom = west
		west = tmp
	else:
		push_error("DiceState.roll_in_place: invalid non-cardinal direction %s" % [dir])


func rolled(dir: Vector2i) -> DiceState:
	var next := clone()
	next.roll_in_place(dir)
	return next


func simulate_path(dirs: Array[Vector2i]) -> DiceState:
	var sim := clone()
	for d in dirs:
		sim.roll_in_place(d)
	return sim
