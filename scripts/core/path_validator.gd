class_name PathValidator
extends RefCounted

const CARDINAL_DIRS: Array[Vector2i] = [
	DiceState.DIR_NORTH,
	DiceState.DIR_SOUTH,
	DiceState.DIR_WEST,
	DiceState.DIR_EAST,
]


static func is_cardinal(dir: Vector2i) -> bool:
	return absi(dir.x) + absi(dir.y) == 1


static func compute_head(start_pos: Vector2i, current_dirs: Array[Vector2i]) -> Vector2i:
	var head := start_pos
	for d in current_dirs:
		head += d
	return head


static func can_step(
	start_pos: Vector2i,
	current_dirs: Array[Vector2i],
	next_dir: Vector2i,
	required_steps: int,
	other_occupied: Array[Vector2i]
) -> bool:
	if required_steps <= 0 or current_dirs.size() >= required_steps:
		return false
	if not is_cardinal(next_dir):
		return false
	if not current_dirs.is_empty() and (current_dirs[-1] + next_dir == Vector2i.ZERO):
		return false
	var next_pos := compute_head(start_pos, current_dirs) + next_dir
	if next_pos.x < 0 or next_pos.x >= BoardState.SIZE or next_pos.y < 0 or next_pos.y >= BoardState.SIZE:
		return false
	if other_occupied.has(next_pos):
		return false
	return true


static func get_legal_next_dirs(
	start_pos: Vector2i,
	current_dirs: Array[Vector2i],
	required_steps: int,
	other_occupied: Array[Vector2i]
) -> Array[Vector2i]:
	var legal: Array[Vector2i] = []
	for d in CARDINAL_DIRS:
		if can_step(start_pos, current_dirs, d, required_steps, other_occupied):
			legal.append(d)
	return legal


static func validate_path(
	start_pos: Vector2i,
	dirs: Array[Vector2i],
	required_steps: int,
	other_occupied: Array[Vector2i]
) -> Dictionary:
	if required_steps <= 0:
		return {"valid": false, "reason": "invalid_step_requirement", "positions": []}
	if dirs.size() != required_steps:
		return {"valid": false, "reason": "wrong_step_count", "positions": []}

	var prefix: Array[Vector2i] = []
	var positions: Array[Vector2i] = []
	var head := start_pos

	for step_dir in dirs:
		if not is_cardinal(step_dir):
			return {"valid": false, "reason": "non_cardinal_step", "positions": []}
		if not prefix.is_empty() and (prefix[-1] + step_dir == Vector2i.ZERO):
			return {"valid": false, "reason": "immediate_backtrack", "positions": []}
		head += step_dir
		if head.x < 0 or head.x >= BoardState.SIZE or head.y < 0 or head.y >= BoardState.SIZE:
			return {"valid": false, "reason": "out_of_bounds", "positions": []}
		if other_occupied.has(head):
			return {"valid": false, "reason": "occupied_cell", "positions": []}
		prefix.append(step_dir)
		positions.append(head)

	return {"valid": true, "reason": "ok", "positions": positions}


static func has_any_valid_path(
	start_pos: Vector2i,
	required_steps: int,
	other_occupied: Array[Vector2i]
) -> bool:
	if required_steps <= 0:
		return false
	var occupied_set := {}
	for p in other_occupied:
		occupied_set[p] = true
	return _dfs_exists(start_pos, Vector2i.ZERO, required_steps, occupied_set)


static func _dfs_exists(
	curr: Vector2i,
	last_dir: Vector2i,
	rem_steps: int,
	occupied_set: Dictionary
) -> bool:
	if rem_steps == 0:
		return true
	for d in CARDINAL_DIRS:
		if last_dir != Vector2i.ZERO and (last_dir + d == Vector2i.ZERO):
			continue
		var nxt := curr + d
		if nxt.x < 0 or nxt.x >= BoardState.SIZE or nxt.y < 0 or nxt.y >= BoardState.SIZE:
			continue
		if occupied_set.has(nxt):
			continue
		if _dfs_exists(nxt, d, rem_steps - 1, occupied_set):
			return true
	return false


static func enumerate_valid_paths(
	start_pos: Vector2i,
	required_steps: int,
	other_occupied: Array[Vector2i]
) -> Array:
	var results: Array = []
	if required_steps <= 0:
		return results
	var occupied_set := {}
	for p in other_occupied:
		occupied_set[p] = true
	var stack: Array[Vector2i] = []
	_dfs_collect(start_pos, Vector2i.ZERO, required_steps, occupied_set, stack, results)
	return results


static func _dfs_collect(
	curr: Vector2i,
	last_dir: Vector2i,
	rem_steps: int,
	occupied_set: Dictionary,
	stack: Array[Vector2i],
	results: Array
) -> void:
	if rem_steps == 0:
		var path_copy: Array[Vector2i] = []
		path_copy.assign(stack)
		results.append({"dirs": path_copy, "end_pos": curr})
		return
	for d in CARDINAL_DIRS:
		if last_dir != Vector2i.ZERO and (last_dir + d == Vector2i.ZERO):
			continue
		var nxt := curr + d
		if nxt.x < 0 or nxt.x >= BoardState.SIZE or nxt.y < 0 or nxt.y >= BoardState.SIZE:
			continue
		if occupied_set.has(nxt):
			continue
		stack.append(d)
		_dfs_collect(nxt, d, rem_steps - 1, occupied_set, stack, results)
		stack.pop_back()
