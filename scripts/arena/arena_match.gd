class_name ArenaMatch
extends Node

@export var initial_seed: int = 0
@export var practice_show_faces: bool = false
@export var vs_quick_bot: bool = true

var match_state: MatchState
var arena_3d: Arena3D
var hud: BroadcastHUD

var _is_animating: bool = false
var _phase_timer: float = 90.0
var _peek_timer: float = 0.0
var _status_message: String = "Inspect your fleet's 3D RPS cubes, then lock in to begin Round 1."


func _ready() -> void:
	arena_3d = Arena3D.new()
	arena_3d.name = "Arena3D"
	add_child(arena_3d)

	hud = BroadcastHUD.new()
	hud.name = "BroadcastHUD"
	add_child(hud)

	_wire_signals()
	start_new_match(initial_seed)


func start_new_match(seed_val: int = 0) -> void:
	match_state = MatchState.create_new(seed_val, false)
	match_state.turn_scored.connect(_on_turn_scored)
	_sync_full_round_view()


func _sync_full_round_view() -> void:
	var cfg := match_state.get_round_config()
	_phase_timer = float(cfg["mem"])
	var show_all_memorize := (match_state.phase == MatchState.Phase.MEMORIZE) or practice_show_faces
	arena_3d.rebuild_from_match(match_state, show_all_memorize, show_all_memorize)
	_status_message = "Memorize Phase: study the 3D cube faces, then press SPACE to lock in."
	_refresh_ui()


func _wire_signals() -> void:
	arena_3d.cell_clicked.connect(_on_cell_clicked)
	arena_3d.cube_clicked.connect(_on_cube_clicked)

	hud.die_selected.connect(_on_die_selected)
	hud.dir_requested.connect(_on_dir_requested)
	hud.undo_requested.connect(_on_undo_requested)
	hud.roll_requested.connect(_on_roll_requested)
	hud.lock_in_memorize_requested.connect(_on_lock_in_memorize)
	hud.toggle_practice_faces_requested.connect(_on_toggle_practice_faces)
	hud.toggle_bot_mode_requested.connect(_on_toggle_bot_mode)
	hud.perk_requested.connect(_on_perk_requested)
	hud.pivot_dir_requested.connect(_on_pivot_dir_requested)
	hud.skip_reaction_requested.connect(_on_skip_reaction)
	hud.challenge_test_resolved.connect(_on_challenge_resolved)
	hud.next_round_requested.connect(_on_next_round)
	hud.restart_match_requested.connect(func() -> void: start_new_match(0))


func _process(delta: float) -> void:
	if match_state == null or _is_animating:
		return

	if _peek_timer > 0.0:
		_peek_timer -= delta
		if _peek_timer <= 0.0:
			match_state.peek_active_for_die = -1
			_refresh_ui()

	if match_state.phase == MatchState.Phase.MEMORIZE:
		_phase_timer -= delta
		if _phase_timer <= 0.0:
			_on_lock_in_memorize()
		else:
			hud.refresh_all(match_state, practice_show_faces, vs_quick_bot, _phase_timer, _status_message, _is_animating)
	elif match_state.phase == MatchState.Phase.SELECT_AND_PATH:
		_phase_timer -= delta
		if _phase_timer <= 0.0:
			_auto_play_timeout_move()
		else:
			hud.refresh_all(match_state, practice_show_faces, vs_quick_bot, _phase_timer, _status_message, _is_animating)


func _unhandled_key_input(event: InputEvent) -> void:
	if _is_animating or not (event is InputEventKey) or not event.pressed or event.echo:
		return

	if event.keycode == KEY_TAB:
		_on_toggle_practice_faces()
		return

	if match_state.phase == MatchState.Phase.MEMORIZE and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER):
		_on_lock_in_memorize()
		return

	if match_state.phase == MatchState.Phase.ROUND_OVER and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER):
		_on_next_round()
		return

	if match_state.phase != MatchState.Phase.SELECT_AND_PATH:
		return
	if vs_quick_bot and match_state.active_player == 1:
		return

	match event.keycode:
		KEY_1:
			_on_die_selected(0)
		KEY_2:
			_on_die_selected(1)
		KEY_3:
			_on_die_selected(2)
		KEY_W, KEY_UP:
			_on_dir_requested(DiceState.DIR_NORTH)
		KEY_S, KEY_DOWN:
			_on_dir_requested(DiceState.DIR_SOUTH)
		KEY_A, KEY_LEFT:
			_on_dir_requested(DiceState.DIR_WEST)
		KEY_D, KEY_RIGHT:
			_on_dir_requested(DiceState.DIR_EAST)
		KEY_BACKSPACE:
			_on_undo_requested()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if match_state.queued_dirs.size() == match_state.required_steps:
				_on_roll_requested()


func _on_lock_in_memorize() -> void:
	if match_state.phase != MatchState.Phase.MEMORIZE:
		return
	match_state.finish_memorize()
	_phase_timer = match_state.current_turn_seconds
	_status_message = "Queue %d steps with WASD or the arrow keys, or click a dashed chalk square." % match_state.required_steps
	_refresh_ui()
	_maybe_trigger_bot_turn()


func _on_cube_clicked(player_idx: int, die_idx: int) -> void:
	if _is_animating or match_state.phase != MatchState.Phase.SELECT_AND_PATH:
		return
	if vs_quick_bot and match_state.active_player == 1:
		return
	if player_idx == match_state.active_player:
		_on_die_selected(die_idx)


func _on_cell_clicked(grid_pos: Vector2i) -> void:
	if _is_animating or match_state.phase != MatchState.Phase.SELECT_AND_PATH:
		return
	if vs_quick_bot and match_state.active_player == 1:
		return
	var start_pos: Vector2i = match_state.dice_positions[match_state.active_player][match_state.selected_die_idx]
	var head := PathValidator.compute_head(start_pos, match_state.queued_dirs)
	var delta := grid_pos - head
	if PathValidator.is_cardinal(delta):
		_on_dir_requested(delta)


func _on_die_selected(die_idx: int) -> void:
	if _is_animating:
		return
	if match_state.select_die(die_idx):
		_refresh_ui()


func _on_dir_requested(dir: Vector2i) -> void:
	if _is_animating:
		return
	if match_state.push_step(dir):
		_refresh_ui()


func _on_undo_requested() -> void:
	if _is_animating:
		return
	if match_state.undo_step():
		_refresh_ui()


func _on_toggle_practice_faces() -> void:
	practice_show_faces = not practice_show_faces
	_refresh_ui()


func _on_toggle_bot_mode() -> void:
	vs_quick_bot = not vs_quick_bot
	_refresh_ui()
	_maybe_trigger_bot_turn()


func _on_perk_requested(perk: int) -> void:
	if _is_animating:
		return
	if match_state.phase == MatchState.Phase.SELECT_AND_PATH:
		if match_state.use_pre_move_perk(perk):
			if perk == PerkSystem.Perk.PEEK:
				_peek_timer = 4.0
			_status_message = "Activated [%s] %s!" % [PerkSystem.code(perk), PerkSystem.display_name(perk)]
			_refresh_ui()
	elif match_state.phase == MatchState.Phase.REACTION_WINDOW and perk == PerkSystem.Perk.SHIELD:
		if match_state.use_reaction_perk(PerkSystem.Perk.SHIELD):
			match_state.finalize_turn_scoring()
			_after_turn_resolved()


func _on_pivot_dir_requested(dir: Vector2i) -> void:
	if _is_animating or match_state.phase != MatchState.Phase.REACTION_WINDOW:
		return
	var p := match_state.active_player
	var d := match_state.selected_die_idx
	if match_state.use_reaction_perk(PerkSystem.Perk.PIVOT, dir):
		_is_animating = true
		_refresh_ui()
		await arena_3d.animate_pivot(p, d, dir)
		_is_animating = false
		if match_state.phase == MatchState.Phase.REACTION_WINDOW:
			match_state.finalize_turn_scoring()
		_after_turn_resolved()


func _on_skip_reaction() -> void:
	if _is_animating or match_state.phase != MatchState.Phase.REACTION_WINDOW:
		return
	match_state.finalize_turn_scoring()
	_after_turn_resolved()


func _on_challenge_resolved(correct: bool) -> void:
	if _is_animating or match_state.phase != MatchState.Phase.CHALLENGE_LOCKDOWN:
		return
	match_state.resolve_challenge(correct)
	_after_turn_resolved()


func _on_next_round() -> void:
	if match_state.advance_to_next_round():
		_sync_full_round_view()


func _on_roll_requested() -> void:
	if _is_animating or match_state.phase != MatchState.Phase.SELECT_AND_PATH:
		return
	if match_state.queued_dirs.size() != match_state.required_steps:
		return

	var moving_player := match_state.active_player
	var moving_die := match_state.selected_die_idx
	var dirs_copy: Array[Vector2i] = []
	dirs_copy.assign(match_state.queued_dirs)

	_is_animating = true
	_refresh_ui()
	await arena_3d.animate_move(moving_player, moving_die, dirs_copy)
	match_state.commit_move(dirs_copy)
	_is_animating = false
	_after_turn_resolved()


func _on_turn_scored(
	player_idx: int,
	die_idx: int,
	bottom_sym: int,
	tile_sym: int,
	delta: int,
	_new_score: int
) -> void:
	var prefix := "R" if player_idx == 0 else "B"
	var tag := "DRAW (0)"
	if delta > 0:
		tag = "WIN (+1)"
	elif delta < 0:
		tag = "LOSE (-1)"
	_status_message = "%s%d Bottom [%s] vs Slab [%s] -> %s" % [
		prefix,
		die_idx + 1,
		DiceState.symbol_name(bottom_sym),
		DiceState.symbol_name(tile_sym),
		tag,
	]
	arena_3d.flash_landing_slab(match_state.pending_landing_pos, delta)


func _after_turn_resolved() -> void:
	if match_state.phase == MatchState.Phase.SELECT_AND_PATH:
		_phase_timer = match_state.current_turn_seconds
	_refresh_ui()
	_maybe_trigger_bot_turn()


func _auto_play_timeout_move() -> void:
	var best := _pick_greedy_move(match_state.active_player)
	if best.is_empty():
		return
	match_state.select_die(int(best["die_idx"]))
	for d in best["dirs"]:
		match_state.push_step(d)
	_on_roll_requested()


func _maybe_trigger_bot_turn() -> void:
	if not vs_quick_bot or _is_animating:
		return
	if match_state.phase != MatchState.Phase.SELECT_AND_PATH or match_state.active_player != 1:
		return

	_is_animating = true
	_refresh_ui()
	await get_tree().create_timer(0.45).timeout
	_is_animating = false
	if match_state.phase != MatchState.Phase.SELECT_AND_PATH or match_state.active_player != 1:
		return

	var move := _pick_greedy_move(1)
	if move.is_empty():
		return
	match_state.select_die(int(move["die_idx"]))
	var dirs: Array[Vector2i] = move["dirs"]
	for d in dirs:
		match_state.push_step(d)
	_refresh_ui()
	await _on_roll_requested_async_bot(dirs)


func _on_roll_requested_async_bot(dirs: Array[Vector2i]) -> void:
	var moving_player := match_state.active_player
	var moving_die := match_state.selected_die_idx
	_is_animating = true
	_refresh_ui()
	await arena_3d.animate_move(moving_player, moving_die, dirs)
	match_state.commit_move(dirs)
	_is_animating = false

	if match_state.phase == MatchState.Phase.CHALLENGE_LOCKDOWN:
		match_state.resolve_challenge(match_state.rng.randf() < 0.65)
	if match_state.phase == MatchState.Phase.REACTION_WINDOW:
		if match_state.perks[1].has(PerkSystem.Perk.SHIELD):
			match_state.use_reaction_perk(PerkSystem.Perk.SHIELD)
		match_state.finalize_turn_scoring()

	if match_state.phase == MatchState.Phase.SELECT_AND_PATH:
		_phase_timer = match_state.current_turn_seconds
	_refresh_ui()


func _pick_greedy_move(player_idx: int) -> Dictionary:
	var best_score := -999
	var best_choice := {}
	for d in match_state.get_movable_dice_indices(player_idx, match_state.required_steps):
		var start_p: Vector2i = match_state.dice_positions[player_idx][d]
		var occ := match_state.get_other_occupied_positions(player_idx, d)
		var paths := PathValidator.enumerate_valid_paths(start_p, match_state.required_steps, occ)
		var base_die: DiceState = match_state.dice_states[player_idx][d]
		for item in paths:
			var dirs: Array[Vector2i] = item["dirs"]
			var end_p: Vector2i = item["end_pos"]
			var sim_die := base_die.simulate_path(dirs)
			var val := DiceState.rps_outcome(sim_die.bottom, match_state.board.get_symbol(end_p)) * 10
			if match_state.board.is_challenge_charged(end_p):
				val += 3
			if val > best_score:
				best_score = val
				best_choice = {"die_idx": d, "dirs": dirs}
	return best_choice


func _refresh_ui() -> void:
	var show_faces := (match_state.phase == MatchState.Phase.MEMORIZE) or practice_show_faces
	arena_3d.refresh_board_overlays(match_state, show_faces, show_faces)
	hud.refresh_all(match_state, show_faces, vs_quick_bot, _phase_timer, _status_message, _is_animating)
