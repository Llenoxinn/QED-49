class_name ArenaMatch
extends Node

@export var initial_seed: int = 0
@export var practice_show_faces: bool = false
@export var vs_quick_bot: bool = true
var reduced_motion: bool = false
var sound_enabled: bool = true

var match_state: MatchState
var arena_3d: Arena3D
var hud: BroadcastHUD
var sound_bank: SoundBank

var _is_animating: bool = false
var _phase_timer: float = 90.0
var _peek_timer: float = 0.0
var _pending_reveal: Dictionary = {}
var _pending_cutin: Dictionary = {}
# The status line is stored untranslated (key + args) so a language switch re-renders it.
var _status_key: String = ""
var _status_args: Array = []

const SETTINGS_PATH := "user://settings.cfg"
const LOCALES: Array[String] = ["en", "ko", "ja"]
const NUMERALS: Array[String] = ["I", "II", "III"]


func _ready() -> void:
	arena_3d = Arena3D.new()
	arena_3d.name = "Arena3D"
	add_child(arena_3d)

	hud = BroadcastHUD.new()
	hud.name = "BroadcastHUD"
	add_child(hud)

	sound_bank = SoundBank.new()
	sound_bank.name = "SoundBank"
	add_child(sound_bank)

	_apply_saved_settings()
	_wire_signals()
	start_new_match(initial_seed)


func start_new_match(seed_val: int = 0) -> void:
	match_state = MatchState.create_new(seed_val, false)
	match_state.turn_scored.connect(_on_turn_scored)
	match_state.round_won.connect(_on_round_won)
	match_state.match_won.connect(_on_match_won)
	_sync_full_round_view()


func _sync_full_round_view() -> void:
	_pending_reveal.clear()
	_pending_cutin.clear()
	var cfg := match_state.get_round_config()
	_phase_timer = float(cfg["mem"])
	var show_all_memorize := (match_state.phase == MatchState.Phase.MEMORIZE) or practice_show_faces
	arena_3d.rebuild_from_match(match_state, show_all_memorize, show_all_memorize)
	arena_3d.play_round_intro_glide()
	_set_status("Memorize phase: study the cube faces, then press Space to lock in.")
	_refresh_ui()
	var round_title := tr("Round %d of %d, %s") % [match_state.round_number, MatchState.MAX_ROUNDS, tr(str(cfg["name"]))]
	hud.show_cutin(round_title, tr("Memorize your fleet."), UWPalette.INK_PRIMARY)


func _wire_signals() -> void:
	arena_3d.cell_clicked.connect(_on_cell_clicked)
	arena_3d.cube_clicked.connect(_on_cube_clicked)
	arena_3d.cube_step_landed.connect(_on_cube_step_landed)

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
	hud.language_requested.connect(_on_language_requested)
	hud.toggle_reduced_motion_requested.connect(_on_toggle_reduced_motion)
	hud.toggle_sound_requested.connect(_on_toggle_sound)
	hud.roll_ready_stamped.connect(func() -> void: sound_bank.play_stamp_thump())
	hud.tally_drawn.connect(func() -> void: sound_bank.play_tally_scratch())
	hud.timer_urgent_tick.connect(func() -> void: sound_bank.play_timer_tick(true))
	hud.net_fold_toggled.connect(func() -> void: sound_bank.play_paper_flip())
	hud.keypad_pressed.connect(func() -> void: sound_bank.play_keypad_press())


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
			_refresh_hud_only()
	elif match_state.phase == MatchState.Phase.SELECT_AND_PATH:
		_phase_timer -= delta
		if _phase_timer <= 0.0:
			_auto_play_timeout_move()
		else:
			_refresh_hud_only()


func _unhandled_key_input(event: InputEvent) -> void:
	if _is_animating or not (event is InputEventKey) or not event.pressed or event.echo:
		return

	if match_state != null and match_state.phase == MatchState.Phase.CHALLENGE_LOCKDOWN:
		return

	if event.keycode == KEY_TAB:
		_on_toggle_practice_faces()
		return

	if event.keycode == KEY_L:
		_on_language_requested()
		return

	if event.keycode == KEY_M:
		_on_toggle_sound()
		return

	if event.keycode == KEY_F:
		if hud.toggle_net_fold():
			sound_bank.play_paper_flip()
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
	_set_status("Queue %d steps with WASD or the arrow keys, or click a dashed chalk square.", [match_state.required_steps])
	sound_bank.play_stamp_thump()
	if not practice_show_faces:
		arena_3d.play_lockdown_sweep(true)
	_refresh_ui()
	var who: String = "Bot" if (vs_quick_bot and match_state.active_player == 1) else ("Red" if match_state.active_player == 0 else "Blue")
	hud.show_cutin(
		tr("%s to move.") % tr(who),
		tr("Queue exactly %d steps, then press 출발.") % match_state.required_steps,
		UWPalette.team_ink(match_state.active_player)
	)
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


func _on_cube_step_landed(_player_idx: int, _die_idx: int, _grid_pos: Vector2i, step_index: int, _is_final: bool) -> void:
	hud.mark_step_consumed(step_index)
	arena_3d.consume_waypoint_marker(step_index)
	sound_bank.play_cube_clack(step_index)


func _on_die_selected(die_idx: int) -> void:
	if _is_animating:
		return
	if match_state.select_die(die_idx):
		sound_bank.play_paper_flip()
		_refresh_ui()


func _on_dir_requested(dir: Vector2i) -> void:
	if _is_animating:
		return
	if match_state.push_step(dir):
		sound_bank.play_chalk_tick()
		_refresh_ui()


func _on_undo_requested() -> void:
	if _is_animating:
		return
	if match_state.undo_step():
		sound_bank.play_chalk_undo()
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
			sound_bank.play_paper_flip()
			if perk == PerkSystem.Perk.PEEK:
				_peek_timer = 4.0
			_set_status("Perk used: %s.", [PerkSystem.display_name(perk)])
			_refresh_ui()
	elif match_state.phase == MatchState.Phase.REACTION_WINDOW and perk == PerkSystem.Perk.SHIELD:
		if match_state.use_reaction_perk(PerkSystem.Perk.SHIELD):
			sound_bank.play_paper_flip()
			match_state.finalize_turn_scoring()
			_after_turn_resolved()


func _on_pivot_dir_requested(dir: Vector2i) -> void:
	if _is_animating or match_state.phase != MatchState.Phase.REACTION_WINDOW:
		return
	var p := match_state.active_player
	var d := match_state.selected_die_idx
	if match_state.use_reaction_perk(PerkSystem.Perk.PIVOT, dir):
		sound_bank.play_paper_flip()
		_is_animating = true
		_refresh_ui()
		await arena_3d.animate_pivot(p, d, dir)
		if not is_inside_tree():
			return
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
	sound_bank.play_result(1 if correct else -1)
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
	if not is_inside_tree():
		return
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
	var tag := "Draw (0)"
	if delta > 0:
		tag = "Win (+1)"
	elif delta < 0:
		tag = "Lose (-1)"
	_set_status("%s %s: bottom %s against slab %s. %s", [
		"Red" if player_idx == 0 else "Blue",
		NUMERALS[die_idx],
		DiceState.symbol_name(bottom_sym),
		DiceState.symbol_name(tile_sym),
		tag,
	])
	_pending_reveal = {
		"player_idx": player_idx,
		"die_idx": die_idx,
		"pos": match_state.pending_landing_pos,
		"bottom_sym": bottom_sym,
		"tile_sym": tile_sym,
		"delta": delta,
	}
	arena_3d.flash_landing_slab(match_state.pending_landing_pos, delta)


func _on_round_won(winner_idx: int, _round_number: int, wins: Array[int]) -> void:
	if match_state.phase == MatchState.Phase.MATCH_OVER:
		return
	var who := "Red" if winner_idx == 0 else "Blue"
	_queue_or_show_cutin(
		tr("%s wins the round.") % tr(who),
		tr("Rounds so far: Red %d, Blue %d.") % [wins[0], wins[1]],
		UWPalette.team_ink(winner_idx)
	)


func _on_match_won(winner_idx: int, _wins: Array[int]) -> void:
	var who := "Red" if winner_idx == 0 else "Blue"
	_queue_or_show_cutin(
		"Q.E.D. ■",
		tr("%s wins the match.") % tr(who),
		UWPalette.team_ink(winner_idx)
	)


func _queue_or_show_cutin(title: String, sub: String, accent: Color) -> void:
	if _pending_reveal.is_empty():
		sound_bank.play_round_fanfare()
		hud.show_cutin(title, sub, accent)
	else:
		_pending_cutin = {"title": title, "sub": sub, "accent": accent}


func _play_pending_reveal() -> void:
	if _pending_reveal.is_empty():
		return
	var rev := _pending_reveal
	_pending_reveal = {}
	sound_bank.play_result(int(rev["delta"]))
	hud.show_outcome_stamp(
		int(rev["bottom_sym"]),
		int(rev["tile_sym"]),
		int(rev["delta"]),
		int(rev["player_idx"])
	)
	await arena_3d.animate_landing_reveal(
		int(rev["player_idx"]),
		int(rev["die_idx"]),
		rev["pos"] as Vector2i,
		int(rev["delta"])
	)
	if not _pending_cutin.is_empty() and is_inside_tree():
		var c := _pending_cutin
		_pending_cutin = {}
		sound_bank.play_round_fanfare()
		hud.show_cutin(str(c["title"]), str(c["sub"]), c["accent"] as Color)


func _after_turn_resolved() -> void:
	if not _pending_reveal.is_empty():
		_is_animating = true
		_refresh_ui()
		await _play_pending_reveal()
		if not is_inside_tree():
			return
		_is_animating = false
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
	if not is_inside_tree():
		return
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
	if not is_inside_tree():
		return
	match_state.commit_move(dirs)

	if match_state.phase == MatchState.Phase.CHALLENGE_LOCKDOWN:
		match_state.resolve_challenge(match_state.rng.randf() < 0.65)
	if match_state.phase == MatchState.Phase.REACTION_WINDOW:
		if match_state.perks[1].has(PerkSystem.Perk.SHIELD):
			match_state.use_reaction_perk(PerkSystem.Perk.SHIELD)
		match_state.finalize_turn_scoring()

	await _play_pending_reveal()
	if not is_inside_tree():
		return
	_is_animating = false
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


func _refresh_hud_only() -> void:
	var show_faces := (match_state.phase == MatchState.Phase.MEMORIZE) or practice_show_faces
	hud.refresh_all(match_state, show_faces, vs_quick_bot, _phase_timer, _status_text(), _is_animating, sound_enabled)


func _refresh_ui() -> void:
	var show_faces := (match_state.phase == MatchState.Phase.MEMORIZE) or practice_show_faces
	arena_3d.refresh_board_overlays(match_state, show_faces, show_faces)
	hud.refresh_all(match_state, show_faces, vs_quick_bot, _phase_timer, _status_text(), _is_animating, sound_enabled)


func _set_status(key: String, args: Array = []) -> void:
	_status_key = key
	_status_args = args


## Translated at display time; string args are keys too (team, symbol, perk names).
func _status_text() -> String:
	if _status_key == "":
		return ""
	if _status_args.is_empty():
		return tr(_status_key)
	var shown: Array = _status_args.map(func(a: Variant) -> Variant: return tr(a) if a is String else a)
	return tr(_status_key) % shown


## First launch follows the OS language (if supported); afterwards the saved settings win.
func _apply_saved_settings() -> void:
	var cfg := ConfigFile.new()
	var loc := OS.get_locale_language()
	if cfg.load(SETTINGS_PATH) == OK:
		loc = str(cfg.get_value("ui", "locale", loc))
		reduced_motion = bool(cfg.get_value("ui", "reduced_motion", false))
		sound_enabled = bool(cfg.get_value("audio", "enabled", true))
	TranslationServer.set_locale(loc if LOCALES.has(loc) else "en")
	arena_3d.set_reduced_motion(reduced_motion)
	hud.set_reduced_motion(reduced_motion)
	sound_bank.enabled = sound_enabled


func _on_toggle_sound() -> void:
	sound_enabled = not sound_enabled
	sound_bank.enabled = sound_enabled
	_save_setting("audio", "enabled", sound_enabled)
	_refresh_ui()


func _save_setting(section: String, key: String, val: Variant) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH) # missing on first save is fine
	cfg.set_value(section, key, val)
	var err := cfg.save(SETTINGS_PATH)
	if err != OK:
		push_warning("Could not save setting %s/%s (%s)" % [section, key, error_string(err)])


func _on_toggle_reduced_motion() -> void:
	reduced_motion = not reduced_motion
	arena_3d.set_reduced_motion(reduced_motion)
	hud.set_reduced_motion(reduced_motion)
	_save_setting("ui", "reduced_motion", reduced_motion)
	_refresh_ui()


func _on_language_requested() -> void:
	var cur := TranslationServer.get_locale().substr(0, 2)
	var next := LOCALES[(LOCALES.find(cur) + 1) % LOCALES.size()]
	TranslationServer.set_locale(next)
	_save_setting("ui", "locale", next)
	_refresh_ui()
