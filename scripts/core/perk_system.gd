class_name PerkSystem
extends RefCounted

enum Perk {
	OVERCLOCK = 0, # [OC] Pre-move: +1 step this turn
	PEEK = 1,      # [PK] Pre-move: 4.0s unfolded net hologram
	FREEZE = 2,    # [FZ] Pre-move: halve opponent's next turn timer
	PIVOT = 3,     # [PV] On landing: tip landed cube 90° once before scoring
	SHIELD = 4,    # [SH] On landing: convert -1 Lose into 0 Draw
}

const MAX_SLOTS := 2
const ALL_PERKS: Array[int] = [
	Perk.OVERCLOCK,
	Perk.PEEK,
	Perk.FREEZE,
	Perk.PIVOT,
	Perk.SHIELD,
]


static func is_pre_move(perk: int) -> bool:
	return perk == Perk.OVERCLOCK or perk == Perk.PEEK or perk == Perk.FREEZE


static func is_post_land(perk: int) -> bool:
	return perk == Perk.PIVOT or perk == Perk.SHIELD


static func code(perk: int) -> String:
	match perk:
		Perk.OVERCLOCK:
			return "OC"
		Perk.PEEK:
			return "PK"
		Perk.FREEZE:
			return "FZ"
		Perk.PIVOT:
			return "PV"
		Perk.SHIELD:
			return "SH"
		_:
			return "??"


static func display_name(perk: int) -> String:
	match perk:
		Perk.OVERCLOCK:
			return "Overclock"
		Perk.PEEK:
			return "Peek"
		Perk.FREEZE:
			return "Freeze"
		Perk.PIVOT:
			return "Pivot"
		Perk.SHIELD:
			return "Shield"
		_:
			return "Unknown"


static func grant_random_unheld(held: Array[int], rng: RandomNumberGenerator) -> int:
	if held.size() >= MAX_SLOTS:
		return -1
	var candidates: Array[int] = []
	for p in ALL_PERKS:
		if not held.has(p):
			candidates.append(p)
	if candidates.is_empty():
		return -1
	var chosen := candidates[rng.randi_range(0, candidates.size() - 1)]
	held.append(chosen)
	return chosen
