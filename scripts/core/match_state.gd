class_name MatchState
extends RefCounted

signal round_started(round_number: int)
signal memorize_finished(round_number: int)
signal turn_started(player_idx: int, required_steps: int, turn_seconds: float)
signal turn_skipped_deadlock(player_idx: int)
signal perk_activated(player_idx: int, perk: int)
signal move_committed(player_idx: int, die_idx: int, path_dirs: Array[Vector2i], landing_pos: Vector2i)
signal challenge_triggered(player_idx: int, landing_pos: Vector2i)
signal challenge_resolved(answering_player: int, correct: bool, recipient_player: int, granted_perk: int)
signal turn_scored(player_idx: int, die_idx: int, bottom_sym: int, tile_sym: int, delta: int, new_score: int)
signal round_won(winner_idx: int, round_number: int, round_wins: Array[int])
signal match_won(winner_idx: int, round_wins: Array[int])

enum Phase {
	MEMORIZE = 0,
	SELECT_AND_PATH = 1,
	CHALLENGE_LOCKDOWN = 2,
	REACTION_WINDOW = 3,
	ROUND_OVER = 4,
	MATCH_OVER = 5,
}

const FLEET_SIZE := 3
const TARGET_SCORE := 5
const TARGET_ROUND_WINS := 3
const MAX_ROUNDS := 5
const TIEBREAKER_PLIES := 40 # 20 full turns

const START_POS_P0: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)] # A1, A2, A3
const START_POS_P1: Array[Vector2i] = [Vector2i(6, 6), Vector2i(5, 6), Vector2i(4, 6)] # G7, G6, G5

const ROUND_CONFIGS: Array[Dictionary] = [
	{"name": "Axiom I",      "mem": 90.0, "turn": 25.0, "nets": 1, "op_shown": true,  "cd": 3},
	{"name": "Blind Proof",  "mem": 75.0, "turn": 20.0, "nets": 1, "op_shown": false, "cd": 3},
	{"name": "Split Thesis", "mem": 75.0, "turn": 18.0, "nets": 2, "op_shown": false, "cd": 3},
	{"name": "Lemma IV",     "mem": 60.0, "turn": 15.0, "nets": 2, "op_shown": false, "cd": 2},
	{"name": "Q.E.D.",       "mem": 60.0, "turn": 12.0, "nets": 3, "op_shown": false, "cd": 2},
]

var rng := RandomNumberGenerator.new()
var elite_mode: bool = false

var board: BoardState
var phase: int = Phase.MEMORIZE
var round_number: int = 1 # 1..5
var ply_count: int = 0
var active_player: int = 0 # 0 = Red, 1 = Blue

var scores: Array[int] = [0, 0]
var round_wins: Array[int] = [0, 0]
var perks: Array = [[], []] # Array[Array[int]]
var dice_states: Array = [[], []] # Array[Array[DiceState]]
var initial_nets: Array = [[], []] # Array[Array[DiceState]] saved for Memorize UI
var dice_positions: Array = [[], []] # Array[Array[Vector2i]]

var base_rolled_steps: int = 3
var required_steps: int = 3
var current_turn_seconds: float = 25.0
var next_turn_frozen: Array[bool] = [false, false]
var peek_active_for_die: int = -1
var overclock_used_this_turn: bool = false
var shield_armed_this_turn: bool = false
var pivot_used_this_turn: bool = false

var selected_die_idx: int = 0
var queued_dirs: Array[Vector2i] = []
var pending_landing_pos: Vector2i = Vector2i.ZERO
var last_round_winner: int = -1
var match_winner: int = -1
var round_operator: Dictionary = {}
var active_challenge: Dictionary = {}


static func create_new(seed_value: int = 0, p_elite_mode: bool = false) -> MatchState:
	var m := MatchState.new()
	if seed_value != 0:
		m.rng.seed = seed_value
	else:
		m.rng.randomize()
	m.elite_mode = p_elite_mode
	m.round_wins = [0, 0]
	m.round_number = 1
	m._setup_round(1)
	return m


func get_round_config() -> Dictionary:
	var idx := clampi(round_number - 1, 0, ROUND_CONFIGS.size() - 1)
	return ROUND_CONFIGS[idx]


func is_operator_visible() -> bool:
	return phase == Phase.MEMORIZE or bool(get_round_config()["op_shown"])


func _setup_round(p_round: int) -> void:
	round_number = p_round
	var cfg := get_round_config()
	board = BoardState.generate(rng, int(cfg["cd"]))
	scores = [0, 0]
	ply_count = 0
	last_round_winner = -1
	next_turn_frozen = [false, false]
	active_challenge = {}
	if round_operator.is_empty() or p_round == 1 or p_round == 3 or p_round == 5:
		round_operator = ChallengeBank.generate_round_operator(rng, p_round)

	var p0_perks: Array[int] = []
	var p1_perks: Array[int] = []
	perks = [p0_perks, p1_perks]

	var p0_pos: Array[Vector2i] = []
	p0_pos.assign(START_POS_P0)
	var p1_pos: Array[Vector2i] = []
	p1_pos.assign(START_POS_P1)
	dice_positions = [p0_pos, p1_pos]

	var distinct_count: int = 3 if elite_mode else int(cfg["nets"])
	dice_states = [_build_fleet_nets(distinct_count), _build_fleet_nets(distinct_count)]
	initial_nets = [
		[dice_states[0][0].clone(), dice_states[0][1].clone(), dice_states[0][2].clone()],
		[dice_states[1][0].clone(), dice_states[1][1].clone(), dice_states[1][2].clone()],
	]

	active_player = (round_number - 1) % 2
	phase = Phase.MEMORIZE
	round_started.emit(round_number)


func _build_fleet_nets(distinct_count: int) -> Array[DiceState]:
	var fleet: Array[DiceState] = []
	if distinct_count <= 1:
		var master := DiceState.generate_random_net(rng)
		fleet = [master.clone(), master.clone(), master.clone()]
	elif distinct_count == 2:
		var commander := DiceState.generate_random_net(rng)
		var flanker := DiceState.generate_random_net(rng)
		fleet = [commander, flanker.clone(), flanker.clone()]
	else:
		fleet = [
			DiceState.generate_random_net(rng),
			DiceState.generate_random_net(rng),
			DiceState.generate_random_net(rng),
		]
	return fleet


func finish_memorize() -> void:
	if phase != Phase.MEMORIZE:
		return
	memorize_finished.emit(round_number)
	_begin_turn(0)


func _begin_turn(consecutive_deadlocks: int) -> void:
	if consecutive_deadlocks >= 2:
		# Mutual fleet deadlock: resolve round immediately to guarantee termination
		var winner := 0 if scores[0] >= scores[1] else 1
		_conclude_round(winner)
		return

	base_rolled_steps = rng.randi_range(3, 5)
	required_steps = base_rolled_steps
	overclock_used_this_turn = false
	shield_armed_this_turn = false
	pivot_used_this_turn = false
	peek_active_for_die = -1
	queued_dirs.clear()

	var cfg := get_round_config()
	current_turn_seconds = float(cfg["turn"])
	if next_turn_frozen[active_player]:
		current_turn_seconds *= 0.5
		next_turn_frozen[active_player] = false

	var movable := get_movable_dice_indices(active_player, required_steps)
	if movable.is_empty():
		turn_skipped_deadlock.emit(active_player)
		active_player = 1 - active_player
		_begin_turn(consecutive_deadlocks + 1)
		return

	selected_die_idx = movable[0]
	phase = Phase.SELECT_AND_PATH
	turn_started.emit(active_player, required_steps, current_turn_seconds)


func get_other_occupied_positions(player_idx: int, moving_die_idx: int) -> Array[Vector2i]:
	var occ: Array[Vector2i] = []
	for p in range(2):
		for d in range(FLEET_SIZE):
			if p == player_idx and d == moving_die_idx:
				continue
			occ.append(dice_positions[p][d])
	return occ


func is_die_movable(player_idx: int, die_idx: int, steps: int = required_steps) -> bool:
	var occ := get_other_occupied_positions(player_idx, die_idx)
	return PathValidator.has_any_valid_path(dice_positions[player_idx][die_idx], steps, occ)


func get_movable_dice_indices(player_idx: int, steps: int = required_steps) -> Array[int]:
	var res: Array[int] = []
	for d in range(FLEET_SIZE):
		if is_die_movable(player_idx, d, steps):
			res.append(d)
	return res


func select_die(die_idx: int) -> bool:
	if phase != Phase.SELECT_AND_PATH:
		return false
	if die_idx < 0 or die_idx >= FLEET_SIZE:
		return false
	if not is_die_movable(active_player, die_idx, required_steps):
		return false
	selected_die_idx = die_idx
	queued_dirs.clear()
	return true


func push_step(dir: Vector2i) -> bool:
	if phase != Phase.SELECT_AND_PATH:
		return false
	var start_pos: Vector2i = dice_positions[active_player][selected_die_idx]
	var occ := get_other_occupied_positions(active_player, selected_die_idx)
	if not PathValidator.can_step(start_pos, queued_dirs, dir, required_steps, occ):
		return false
	queued_dirs.append(dir)
	return true


func undo_step() -> bool:
	if phase != Phase.SELECT_AND_PATH or queued_dirs.is_empty():
		return false
	queued_dirs.pop_back()
	return true


func use_pre_move_perk(perk: int) -> bool:
	if phase != Phase.SELECT_AND_PATH or not PerkSystem.is_pre_move(perk):
		return false
	var player_perks: Array[int] = perks[active_player]
	var slot_idx := player_perks.find(perk)
	if slot_idx == -1:
		return false

	match perk:
		PerkSystem.Perk.OVERCLOCK:
			if overclock_used_this_turn:
				return false
			var boosted_steps := required_steps + 1
			var movable := get_movable_dice_indices(active_player, boosted_steps)
			if movable.is_empty():
				return false
			required_steps = boosted_steps
			overclock_used_this_turn = true
			if not movable.has(selected_die_idx):
				selected_die_idx = movable[0]
				queued_dirs.clear()
		PerkSystem.Perk.PEEK:
			peek_active_for_die = selected_die_idx
		PerkSystem.Perk.FREEZE:
			var opp := 1 - active_player
			if next_turn_frozen[opp]:
				return false
			next_turn_frozen[opp] = true

	player_perks.remove_at(slot_idx)
	perk_activated.emit(active_player, perk)
	return true


func commit_move(explicit_dirs: Array[Vector2i] = []) -> bool:
	if phase != Phase.SELECT_AND_PATH:
		return false
	var dirs_to_run: Array[Vector2i] = []
	if not explicit_dirs.is_empty():
		dirs_to_run.assign(explicit_dirs)
	else:
		dirs_to_run.assign(queued_dirs)

	var start_pos: Vector2i = dice_positions[active_player][selected_die_idx]
	var occ := get_other_occupied_positions(active_player, selected_die_idx)
	var check := PathValidator.validate_path(start_pos, dirs_to_run, required_steps, occ)
	if not bool(check["valid"]):
		return false

	var die: DiceState = dice_states[active_player][selected_die_idx]
	for step_dir in dirs_to_run:
		die.roll_in_place(step_dir)

	var positions: Array = check["positions"]
	pending_landing_pos = positions[-1]
	dice_positions[active_player][selected_die_idx] = pending_landing_pos
	queued_dirs.clear()
	move_committed.emit(active_player, selected_die_idx, dirs_to_run, pending_landing_pos)

	if board.trigger_challenge(pending_landing_pos):
		active_challenge = ChallengeBank.generate_problem(rng, round_number, round_operator)
		phase = Phase.CHALLENGE_LOCKDOWN
		challenge_triggered.emit(active_player, pending_landing_pos)
		return true

	_enter_reaction_or_score()
	return true


func resolve_challenge(answered_correctly: bool) -> void:
	if phase != Phase.CHALLENGE_LOCKDOWN:
		return
	active_challenge = {}
	var recipient := active_player if answered_correctly else (1 - active_player)
	var rec_perks: Array[int] = perks[recipient]
	var granted := PerkSystem.grant_random_unheld(rec_perks, rng)
	challenge_resolved.emit(active_player, answered_correctly, recipient, granted)
	_enter_reaction_or_score()


func _preview_raw_outcome() -> int:
	var die: DiceState = dice_states[active_player][selected_die_idx]
	var tile_sym := board.get_symbol(pending_landing_pos)
	return DiceState.rps_outcome(die.bottom, tile_sym)


func has_usable_reaction_perk() -> bool:
	var player_perks: Array[int] = perks[active_player]
	if player_perks.has(PerkSystem.Perk.PIVOT) and not pivot_used_this_turn:
		return true
	if player_perks.has(PerkSystem.Perk.SHIELD) and not shield_armed_this_turn and _preview_raw_outcome() < 0:
		return true
	return false


func _enter_reaction_or_score() -> void:
	if has_usable_reaction_perk():
		phase = Phase.REACTION_WINDOW
	else:
		finalize_turn_scoring()


func use_reaction_perk(perk: int, pivot_dir: Vector2i = Vector2i.ZERO) -> bool:
	if phase != Phase.REACTION_WINDOW or not PerkSystem.is_post_land(perk):
		return false
	var player_perks: Array[int] = perks[active_player]
	var slot_idx := player_perks.find(perk)
	if slot_idx == -1:
		return false

	if perk == PerkSystem.Perk.PIVOT:
		if pivot_used_this_turn or not PathValidator.is_cardinal(pivot_dir):
			return false
		var die: DiceState = dice_states[active_player][selected_die_idx]
		die.roll_in_place(pivot_dir)
		pivot_used_this_turn = true
	elif perk == PerkSystem.Perk.SHIELD:
		if shield_armed_this_turn or _preview_raw_outcome() >= 0:
			return false
		shield_armed_this_turn = true

	player_perks.remove_at(slot_idx)
	perk_activated.emit(active_player, perk)
	return true


func finalize_turn_scoring() -> void:
	if phase != Phase.SELECT_AND_PATH and phase != Phase.CHALLENGE_LOCKDOWN and phase != Phase.REACTION_WINDOW:
		return
	var die: DiceState = dice_states[active_player][selected_die_idx]
	var tile_sym := board.get_symbol(pending_landing_pos)
	var delta := DiceState.rps_outcome(die.bottom, tile_sym)
	if delta < 0 and shield_armed_this_turn:
		delta = 0

	scores[active_player] += delta
	turn_scored.emit(active_player, selected_die_idx, die.bottom, tile_sym, delta, scores[active_player])

	board.tick_cooldowns()
	ply_count += 1
	_advance_after_turn_end()


func _conclude_round(winner: int) -> void:
	last_round_winner = winner
	round_wins[winner] += 1
	if round_wins[winner] >= TARGET_ROUND_WINS or round_number >= MAX_ROUNDS:
		match_winner = 0 if round_wins[0] > round_wins[1] else 1
		phase = Phase.MATCH_OVER
		round_won.emit(winner, round_number, round_wins.duplicate())
		match_won.emit(match_winner, round_wins.duplicate())
	else:
		phase = Phase.ROUND_OVER
		round_won.emit(winner, round_number, round_wins.duplicate())


func _advance_after_turn_end() -> void:
	var winner := _check_round_winner()
	if winner != -1:
		_conclude_round(winner)
		return

	active_player = 1 - active_player
	_begin_turn(0)


func _check_round_winner() -> int:
	if scores[0] >= TARGET_SCORE:
		return 0
	if scores[1] >= TARGET_SCORE:
		return 1
	if ply_count >= TIEBREAKER_PLIES and scores[0] != scores[1]:
		return 0 if scores[0] > scores[1] else 1
	return -1


func advance_to_next_round() -> bool:
	if phase != Phase.ROUND_OVER or round_number >= MAX_ROUNDS:
		return false
	_setup_round(round_number + 1)
	return true


func clone() -> MatchState:
	var c := MatchState.new()
	c.rng.seed = rng.seed
	c.rng.state = rng.state
	c.elite_mode = elite_mode
	c.board = board.clone()
	c.phase = phase
	c.round_number = round_number
	c.ply_count = ply_count
	c.active_player = active_player
	c.scores.assign(scores)
	c.round_wins.assign(round_wins)

	var p0_pk: Array[int] = []
	p0_pk.assign(perks[0])
	var p1_pk: Array[int] = []
	p1_pk.assign(perks[1])
	c.perks = [p0_pk, p1_pk]

	var p0_pos: Array[Vector2i] = []
	p0_pos.assign(dice_positions[0])
	var p1_pos: Array[Vector2i] = []
	p1_pos.assign(dice_positions[1])
	c.dice_positions = [p0_pos, p1_pos]

	var p0_dice: Array[DiceState] = [
		dice_states[0][0].clone(), dice_states[0][1].clone(), dice_states[0][2].clone()
	]
	var p1_dice: Array[DiceState] = [
		dice_states[1][0].clone(), dice_states[1][1].clone(), dice_states[1][2].clone()
	]
	c.dice_states = [p0_dice, p1_dice]

	var p0_init: Array[DiceState] = [
		initial_nets[0][0].clone(), initial_nets[0][1].clone(), initial_nets[0][2].clone()
	]
	var p1_init: Array[DiceState] = [
		initial_nets[1][0].clone(), initial_nets[1][1].clone(), initial_nets[1][2].clone()
	]
	c.initial_nets = [p0_init, p1_init]

	c.base_rolled_steps = base_rolled_steps
	c.required_steps = required_steps
	c.current_turn_seconds = current_turn_seconds
	c.next_turn_frozen.assign(next_turn_frozen)
	c.peek_active_for_die = peek_active_for_die
	c.overclock_used_this_turn = overclock_used_this_turn
	c.shield_armed_this_turn = shield_armed_this_turn
	c.pivot_used_this_turn = pivot_used_this_turn
	c.selected_die_idx = selected_die_idx
	c.queued_dirs.assign(queued_dirs)
	c.pending_landing_pos = pending_landing_pos
	c.last_round_winner = last_round_winner
	c.match_winner = match_winner
	c.round_operator = round_operator.duplicate(true)
	c.active_challenge = active_challenge.duplicate(true)
	return c
