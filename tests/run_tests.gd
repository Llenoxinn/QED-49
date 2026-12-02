extends SceneTree

var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	await process_frame
	print("=== Q.E.D. 49 Headless Test Suite (M1 + M2) ===")
	_test_dice_state()
	_test_board_state()
	_test_path_validator()
	_test_challenge_bank()
	_test_match_state_and_perks()
	await _test_m2_arena_scene_wiring()
	await _test_sound_bank()
	_test_memorize_lab_3d()
	_test_challenge_keypad()
	_test_i18n()

	print("=== Summary: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _expect(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL: " + msg)


func _test_dice_state() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4901
	for i in range(40):
		var net := DiceState.generate_random_net(rng)
		_expect(net.is_valid_distribution(), "Random net #%d has 2R/2P/2S" % i)

	# Use 6 distinct integers to verify exact cyclic permutations without face-collision ambiguity
	var ref := DiceState.from_faces(10, 20, 30, 40, 50, 60)

	var r_n := ref.rolled(DiceState.DIR_NORTH)
	_expect(
		r_n.top == 40 and r_n.north == 10 and r_n.bottom == 30 and r_n.south == 20
		and r_n.east == 50 and r_n.west == 60,
		"Roll North cycle exact"
	)

	var r_s := ref.rolled(DiceState.DIR_SOUTH)
	_expect(
		r_s.top == 30 and r_s.south == 10 and r_s.bottom == 40 and r_s.north == 20
		and r_s.east == 50 and r_s.west == 60,
		"Roll South cycle exact"
	)

	var r_e := ref.rolled(DiceState.DIR_EAST)
	_expect(
		r_e.top == 60 and r_e.east == 10 and r_e.bottom == 50 and r_e.west == 20
		and r_e.north == 30 and r_e.south == 40,
		"Roll East cycle exact"
	)

	var r_w := ref.rolled(DiceState.DIR_WEST)
	_expect(
		r_w.top == 50 and r_w.west == 10 and r_w.bottom == 60 and r_w.east == 20
		and r_w.north == 30 and r_w.south == 40,
		"Roll West cycle exact"
	)

	# 4 rolls in any cardinal direction returns to identity
	for dir in PathValidator.CARDINAL_DIRS:
		var seq: Array[Vector2i] = [dir, dir, dir, dir]
		_expect(ref.simulate_path(seq).equals(ref), "4x roll identity for %s" % [dir])

	# Opposite roll pairs cancel out
	_expect(ref.rolled(DiceState.DIR_NORTH).rolled(DiceState.DIR_SOUTH).equals(ref), "North+South inverse")
	_expect(ref.rolled(DiceState.DIR_EAST).rolled(DiceState.DIR_WEST).equals(ref), "East+West inverse")

	# Non-commutativity: North->East != East->North (same endpoint, different orientation!)
	var ne := ref.rolled(DiceState.DIR_NORTH).rolled(DiceState.DIR_EAST)
	var en := ref.rolled(DiceState.DIR_EAST).rolled(DiceState.DIR_NORTH)
	_expect(not ne.equals(en), "3D cube rotation is non-commutative (N->E != E->N)")

	# RPS outcomes
	_expect(DiceState.rps_outcome(DiceState.Symbol.ROCK, DiceState.Symbol.SCISSORS) == 1, "Rock beats Scissors")
	_expect(DiceState.rps_outcome(DiceState.Symbol.SCISSORS, DiceState.Symbol.PAPER) == 1, "Scissors beats Paper")
	_expect(DiceState.rps_outcome(DiceState.Symbol.PAPER, DiceState.Symbol.ROCK) == 1, "Paper beats Rock")
	_expect(DiceState.rps_outcome(DiceState.Symbol.ROCK, DiceState.Symbol.PAPER) == -1, "Rock loses to Paper")
	_expect(DiceState.rps_outcome(DiceState.Symbol.PAPER, DiceState.Symbol.PAPER) == 0, "Paper draws Paper")


func _test_board_state() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4902
	var b := BoardState.generate(rng, 3)

	var counts := [0, 0, 0]
	for r in range(BoardState.SIZE):
		for c in range(BoardState.SIZE):
			counts[b.get_symbol(Vector2i(c, r))] += 1
	_expect(counts[0] >= 16 and counts[1] >= 16 and counts[2] >= 16, "Balanced 17/16/16 RPS board")
	_expect(counts[0] + counts[1] + counts[2] == 49, "Total 49 slabs")

	var d_pos := Vector2i(3, 3)
	var b2_pos := Vector2i(1, 1)
	_expect(b.is_challenge_charged(d_pos), "D4 challenge initially charged")
	_expect(b.trigger_challenge(d_pos), "Triggering D4 challenge succeeds")
	_expect(not b.is_challenge_charged(d_pos), "D4 on cooldown immediately after trigger")
	_expect(not b.trigger_challenge(d_pos), "Cannot re-trigger D4 while on cooldown")

	b.tick_cooldowns()
	# Trigger B2 one turn after D4 to verify staggered concurrent cooldowns
	_expect(b.trigger_challenge(b2_pos), "Triggering B2 while D4 recharging succeeds")
	b.tick_cooldowns()
	_expect(not b.is_challenge_charged(d_pos), "D4 still recharging after 2 ticks")
	_expect(not b.is_challenge_charged(b2_pos), "B2 still recharging after 1 tick")
	b.tick_cooldowns()
	_expect(b.is_challenge_charged(d_pos), "D4 recharged after 3 ticks")
	_expect(not b.is_challenge_charged(b2_pos), "B2 still has 1 tick left when D4 recharges")
	b.tick_cooldowns()
	_expect(b.is_challenge_charged(b2_pos), "B2 recharged on staggered 3rd tick")


func _test_path_validator() -> void:
	var occ: Array[Vector2i] = [Vector2i(2, 0)]
	var start := Vector2i(0, 0)

	# Out of bounds rejected
	var oob: Array[Vector2i] = [DiceState.DIR_NORTH, DiceState.DIR_EAST, DiceState.DIR_SOUTH]
	_expect(not bool(PathValidator.validate_path(start, oob, 3, occ)["valid"]), "Reject out-of-bounds step")

	# Immediate 180-degree backtrack rejected
	var backtrack: Array[Vector2i] = [DiceState.DIR_EAST, DiceState.DIR_WEST, DiceState.DIR_SOUTH]
	var bt_res := PathValidator.validate_path(start, backtrack, 3, occ)
	_expect(not bool(bt_res["valid"]) and bt_res["reason"] == "immediate_backtrack", "Reject 180 backtrack")

	# Passing through occupied cell (2,0) rejected
	var hit_occ: Array[Vector2i] = [DiceState.DIR_EAST, DiceState.DIR_EAST, DiceState.DIR_SOUTH]
	var occ_res := PathValidator.validate_path(start, hit_occ, 3, occ)
	_expect(not bool(occ_res["valid"]) and occ_res["reason"] == "occupied_cell", "Reject occupied cell traversal")

	# 4-step square loop returning to vacated start_pos IS legal (no adjacent reversal)
	var loop4: Array[Vector2i] = [
		DiceState.DIR_EAST, DiceState.DIR_SOUTH, DiceState.DIR_WEST, DiceState.DIR_NORTH
	]
	var loop_res := PathValidator.validate_path(start, loop4, 4, occ)
	_expect(bool(loop_res["valid"]), "4-step loop back to vacated origin is legal")

	# Boxed-in corner deadlock detection
	var boxed_occ: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1)]
	_expect(not PathValidator.has_any_valid_path(Vector2i(0, 0), 3, boxed_occ), "Detect boxed-in corner deadlock")
	_expect(PathValidator.has_any_valid_path(Vector2i(3, 3), 4, boxed_occ), "Open center has valid 4-step paths")


func _test_challenge_bank() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4915
	var all_int := true
	var all_check := true
	var saw_op := false
	for r in range(1, 6):
		var op := ChallengeBank.generate_round_operator(rng, r)
		_expect(str(op.get("formula", "")).find("⋄") != -1, "Round %d operator formats cleanly" % r)
		_expect(ChallengeBank.eval_operator(op, 3, 4) == ChallengeBank.eval_operator(op, 3, 4), "Operator deterministic in R%d" % r)
		for _i in range(50):
			var prob := ChallengeBank.generate_problem(rng, r, op)
			var ans = prob.get("answer", null)
			if not (ans is int) or absi(int(ans)) > 999:
				all_int = false
			if bool(prob.get("uses_round_op", false)):
				saw_op = true
			if not ChallengeBank.check_answer(prob, str(ans)):
				all_check = false
			if ChallengeBank.check_answer(prob, str(int(ans) + 1)):
				all_check = false
			if ChallengeBank.check_answer(prob, "") or ChallengeBank.check_answer(prob, "-") or ChallengeBank.check_answer(prob, "abc"):
				all_check = false
	_expect(all_int, "250 seeded ChallengeBank problems return bounded exact integers")
	_expect(all_check, "ChallengeBank.check_answer validates exact integer answers and rejects invalid text")
	_expect(saw_op, "ChallengeBank generates round binary operator problems")


func _test_match_state_and_perks() -> void:
	var m := MatchState.create_new(1337, false)
	_expect(m.phase == MatchState.Phase.MEMORIZE, "Starts in MEMORIZE phase")
	_expect(not m.round_operator.is_empty() and m.is_operator_visible(), "Round 1 generates visible operator in Memorize")

	# Round 1 uses 1 shared net across all 3 fleet dice (P10)
	_expect(
		m.dice_states[0][0].equals(m.dice_states[0][1]) and m.dice_states[0][1].equals(m.dice_states[0][2]),
		"Round 1 shares 1 master net across fleet"
	)

	m.finish_memorize()
	_expect(m.phase == MatchState.Phase.SELECT_AND_PATH, "Transitions to SELECT_AND_PATH")
	_expect(m.active_player == 0, "Player 0 starts Round 1")
	_expect(m.is_operator_visible(), "Round 1 operator remains visible during play")

	# Test clone isolation (P3)
	var sim := m.clone()
	sim.scores[0] = 99
	sim.round_operator["c1"] = 999
	_expect(m.scores[0] == 0, "MatchState.clone() isolates scores")
	_expect(int(m.round_operator["c1"]) != 999, "MatchState.clone() isolates round_operator")

	# Force a deterministic 3-step move onto Challenge Cell C3 = Vector2i(2, 2) from R2 at Vector2i(1, 0):
	# Path: South (1,1) -> South (1,2) -> East (2,2) = 3 steps!
	m.required_steps = 3
	_expect(m.select_die(1), "Select R2 at (1,0)")
	var to_c3: Array[Vector2i] = [DiceState.DIR_SOUTH, DiceState.DIR_SOUTH, DiceState.DIR_EAST]
	_expect(m.commit_move(to_c3), "Commit 3-step path onto C3 challenge cell")
	_expect(m.phase == MatchState.Phase.CHALLENGE_LOCKDOWN, "Landing on charged C3 enters CHALLENGE_LOCKDOWN")
	_expect(not m.active_challenge.is_empty() and ChallengeBank.check_answer(m.active_challenge, str(m.active_challenge["answer"])), "Challenge cell generates deterministic ChallengeBank problem")

	# Wrong answer gifts a perk to Player 1!
	m.resolve_challenge(false)
	_expect(m.active_challenge.is_empty(), "Resolving challenge clears active_challenge")
	_expect(m.perks[0].is_empty() and m.perks[1].size() == 1, "Failed challenge gifts perk to opponent")
	_expect(m.active_player == 1, "Turn passed to Player 1 after scoring")

	# Grant Overclock + Freeze to Player 1 and test pre-move activation
	var p1_perks: Array[int] = [PerkSystem.Perk.OVERCLOCK, PerkSystem.Perk.FREEZE]
	m.perks[1] = p1_perks
	var before_steps := m.required_steps
	_expect(m.use_pre_move_perk(PerkSystem.Perk.OVERCLOCK), "Activate Overclock")
	_expect(m.required_steps == before_steps + 1, "Overclock adds +1 step")
	_expect(m.use_pre_move_perk(PerkSystem.Perk.FREEZE), "Activate Freeze")
	_expect(m.next_turn_frozen[0], "Freeze marks opponent's next turn timer")

	# Test Shield reaction perk nullifying a guaranteed loss
	var m2 := MatchState.create_new(2026, false)
	m2.finish_memorize()
	m2.required_steps = 3
	m2.select_die(2) # R3 at (2,0)
	var shield_arr: Array[int] = [PerkSystem.Perk.SHIELD]
	m2.perks[0] = shield_arr
	# Route (2,0) -> (3,0) -> (3,1) -> (4,1) avoids all challenge cells!
	var safe_route: Array[Vector2i] = [DiceState.DIR_EAST, DiceState.DIR_SOUTH, DiceState.DIR_EAST]
	var predicted_die: DiceState = m2.dice_states[0][2].simulate_path(safe_route)
	# Force destination slab (4,1) to beat predicted_die.bottom so raw outcome is -1 (Lose)
	var beating_tile := (predicted_die.bottom + 1) % 3
	m2.board.set_symbol(Vector2i(4, 1), beating_tile)
	_expect(m2.commit_move(safe_route), "Commit move onto losing slab while holding Shield")
	_expect(m2.phase == MatchState.Phase.REACTION_WINDOW, "Pauses in REACTION_WINDOW when holding Shield on loss")
	_expect(m2.use_reaction_perk(PerkSystem.Perk.SHIELD), "Activate Shield reaction perk")
	m2.finalize_turn_scoring()
	_expect(m2.scores[0] == 0, "Shield converts -1 loss into 0 draw")

	# Test round win at +5 and progressive net ramp in Round 3 (2 nets) & Round 5 (3 nets)
	m2.scores[0] = 4
	m2.active_player = 0
	m2.phase = MatchState.Phase.SELECT_AND_PATH
	m2.pending_landing_pos = Vector2i(3, 1)
	var winning_die: DiceState = m2.dice_states[0][m2.selected_die_idx]
	m2.board.set_symbol(Vector2i(3, 1), (winning_die.bottom + 2) % 3) # bottom beats tile -> +1
	m2.finalize_turn_scoring()
	_expect(m2.phase == MatchState.Phase.ROUND_OVER and m2.round_wins[0] == 1, "Reaching +5 wins Round 1")

	var r1_op_formula := str(m2.round_operator["formula"])
	_expect(m2.advance_to_next_round() and m2.round_number == 2, "Advance to Round 2")
	_expect(str(m2.round_operator["formula"]) == r1_op_formula and m2.is_operator_visible(), "Round 2 keeps R1 operator and shows during Memorize")
	m2.finish_memorize()
	_expect(not m2.is_operator_visible(), "Round 2 hides operator after Memorize")
	m2.phase = MatchState.Phase.ROUND_OVER
	_expect(m2.advance_to_next_round() and m2.round_number == 3, "Advance to Round 3")
	_expect(not m2.round_operator.is_empty(), "Round 3 keeps valid operator")
	# Round 3: D1 is Commander, D2 & D3 share Flanker net
	_expect(m2.dice_states[0][1].equals(m2.dice_states[0][2]), "Round 3 flanker dice D2/D3 share net")

	# Test mutual fleet deadlock safety (terminates cleanly without infinite recursion or cooldown drift)
	var m_dead := MatchState.create_new(9001, false)
	# Pack all 6 dice into top-left 2x3 corner so every die's neighbors are either walls or occupied!
	# Wait: outer edge of 2x3 still has open neighbors, so let's verify single-player corner deadlock skip:
	var p0_trapped: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]
	var p1_wall: Array[Vector2i] = [Vector2i(2, 0), Vector2i(1, 1), Vector2i(0, 2)]
	m_dead.dice_positions = [p0_trapped, p1_wall]
	m_dead.board.trigger_challenge(Vector2i(3, 3))
	var cd_before := m_dead.board.get_challenge_cooldown(Vector2i(3, 3))
	m_dead.finish_memorize()
	_expect(m_dead.active_player == 1, "Completely walled Player 0 skips turn cleanly to Player 1")
	_expect(
		m_dead.board.get_challenge_cooldown(Vector2i(3, 3)) == cd_before,
		"Deadlock skip does not artificially tick challenge cooldowns"
	)


func _test_m2_arena_scene_wiring() -> void:
	var packed: PackedScene = load("res://scenes/arena_match.tscn")
	_expect(packed != null, "arena_match.tscn loads cleanly")
	var match_node: ArenaMatch = packed.instantiate()
	root.add_child(match_node)

	_expect(match_node.arena_3d != null, "Arena3D node instantiated")
	_expect(match_node.hud != null, "BroadcastHUD node instantiated")
	_expect(match_node.arena_3d.grid_to_world(Vector2i(3, 3)) == Vector3.ZERO, "Center slab D4 maps to 3D origin")

	# Lock in from Memorize and verify interactive step queueing updates state cleanly
	match_node._on_lock_in_memorize()
	_expect(match_node.match_state.phase == MatchState.Phase.SELECT_AND_PATH, "ArenaMatch transitions to SELECT_AND_PATH")
	match_node._on_dir_requested(DiceState.DIR_SOUTH)
	_expect(match_node.match_state.queued_dirs.size() == 1, "HUD/Input direction queues 1 step on MatchState")
	match_node._on_undo_requested()
	_expect(match_node.match_state.queued_dirs.is_empty(), "Undo clears queued step cleanly")

	# Verify ChallengeLockdown opens ChallengeKeypad and hides QuestionCard
	match_node.match_state.required_steps = 3
	match_node.match_state.select_die(1)
	var to_c3: Array[Vector2i] = [DiceState.DIR_SOUTH, DiceState.DIR_SOUTH, DiceState.DIR_EAST]
	match_node.match_state.commit_move(to_c3)
	match_node._refresh_ui()
	_expect(match_node.hud._challenge_keypad.visible and not match_node.hud._question_card.visible, "CHALLENGE_LOCKDOWN shows ChallengeKeypad and hides question card")
	match_node.match_state.resolve_challenge(true)
	match_node._refresh_ui()
	_expect(not match_node.hud._challenge_keypad.visible and match_node.hud._question_card.visible and match_node.match_state.perks[0].size() == 1, "Resolving ChallengeKeypad closes keypad and grants perk")

	_test_motion_and_reduced_motion(match_node)
	match_node.queue_free()
	await process_frame


func _test_motion_and_reduced_motion(match_node: ArenaMatch) -> void:
	var orig_rm := match_node.reduced_motion
	match_node.arena_3d.set_reduced_motion(true)
	match_node.hud.set_reduced_motion(true)
	_expect(match_node.arena_3d.reduced_motion and match_node.hud.reduced_motion, "reduced_motion sets on Arena3D and HUD")
	var all_rigs_reduced := true
	for p in range(2):
		for rig in match_node.arena_3d._fleet_rigs[p]:
			if not (rig as CubeRig3D).reduced_motion:
				all_rigs_reduced = false
	_expect(all_rigs_reduced, "reduced_motion propagates to all 6 CubeRig3D instances")

	var sample_rig: CubeRig3D = match_node.arena_3d._fleet_rigs[0][0]
	var face_mat: ShaderMaterial = sample_rig._face_mats["top"]
	var icon_mat: ShaderMaterial = sample_rig._icon_mats["top"]
	_expect(face_mat.get_shader_parameter("blind_mix") != null, "plaster_cube_face exposes blind_mix uniform")
	_expect(icon_mat.get_shader_parameter("opacity") != null, "worn_decal exposes opacity uniform")

	match_node.arena_3d.set_reduced_motion(false)
	match_node.hud.set_reduced_motion(false)
	match_node.arena_3d.play_lockdown_sweep(true)
	match_node.hud.show_cutin("Round 1 of 5, Axiom I", "Memorize your fleet.", UWPalette.INK_PRIMARY)
	match_node.hud.show_outcome_stamp(DiceState.Symbol.ROCK, DiceState.Symbol.SCISSORS, 1, 0)
	_expect(match_node.hud._outcome_stamp.visible and match_node.hud._cutin_host.visible, "Stamp and cut-in run headlessly")

	match_node.arena_3d.set_reduced_motion(orig_rm)
	match_node.hud.set_reduced_motion(orig_rm)


func _test_sound_bank() -> void:
	var sb := SoundBank.new()
	root.add_child(sb)
	var names := sb.get_clip_names()
	_expect(names.size() >= 10, "SoundBank synthesizes >= 10 procedural clips (%d)" % names.size())
	var all_valid := true
	for clip_name in names:
		var wav: AudioStreamWAV = sb.get_clip(str(clip_name))
		if wav == null or wav.format != AudioStreamWAV.FORMAT_16_BITS or wav.mix_rate != SoundBank.SAMPLE_RATE:
			all_valid = false
			break
		if wav.data.is_empty() or wav.data.size() % 2 != 0:
			all_valid = false
			break
	_expect(all_valid, "All SoundBank AudioStreamWAV buffers are valid 16-bit PCM")

	sb.enabled = true
	sb.play_cube_clack(2)
	sb.play_chalk_tick()
	sb.play_stamp_thump()
	sb.play_result(1)
	sb.play_keypad_press()
	sb.enabled = false
	sb.play_round_fanfare()
	_expect(true, "SoundBank playback calls run safely headlessly")
	sb.queue_free()
	await process_frame


func _test_memorize_lab_3d() -> void:
	var lab := MemorizeLab3D.new()
	root.add_child(lab)
	var m := MatchState.create_new(4917, false)
	lab.set_net_context(m.initial_nets[0], 0, 0, 1, str(m.round_operator["formula"]), false)
	lab.set_fold(0.0)
	_expect(is_zero_approx((lab._hinges["north"] as Node3D).rotation.x), "Unfolded lab sets hinge angle to 0")
	lab.set_fold(1.0)
	_expect(is_equal_approx((lab._hinges["north"] as Node3D).rotation.x, -PI * 0.5), "Folded lab sets North hinge to -PI/2")
	_expect(is_equal_approx((lab._hinges["bottom"] as Node3D).rotation.x, PI * 0.5), "Folded lab sets Bottom hinge to +PI/2")
	lab._toggle_anchor("bottom")
	_expect((lab._anchor_rings["bottom"] as MeshInstance3D).visible, "Anchor chip toggles 3D anchor pin")
	lab.free()


func _test_challenge_keypad() -> void:
	var kp := ChallengeKeypad.new()
	root.add_child(kp)
	var prob := {
		"category_key": "Binary Operator",
		"prompt_key": "Evaluate the expression:",
		"expression": "2 ⋄ 3 = ?",
		"answer": -14,
		"uses_round_op": true,
	}
	kp.open_challenge(prob, "a ⋄ b = 2a − 6b", true, true)
	_expect(kp.is_active(), "ChallengeKeypad becomes active when opened")
	kp.press_digit("1")
	kp.press_digit("4")
	kp.toggle_sign()
	_expect(kp.get_input_text() == "-14", "Keypad digits and sign toggle compose -14")
	kp.backspace()
	_expect(kp.get_input_text() == "-1", "Keypad backspace removes last digit")
	kp.press_digit("4")
	kp.submit_now()
	_expect(not kp.is_active() and kp.get_last_result(), "ChallengeKeypad validates exact answer -14")
	kp.open_challenge(prob, "a ⋄ b = 2a − 6b", false, true)
	kp.press_digit("9")
	kp.clear_input()
	_expect(kp.get_input_text() == "", "Keypad clear resets entry")
	kp.submit_now()
	_expect(not kp.get_last_result(), "Empty keypad submission evaluates false")
	kp.free()


# Every UI string exists in en/ko/ja with the same placeholders, and the bundled fonts
# (with their Japanese fallbacks) can draw every character of it.
func _test_i18n() -> void:
	var f := FileAccess.open("res://assets/i18n/strings.csv", FileAccess.READ)
	_expect(f != null, "assets/i18n/strings.csv opens")
	if f == null:
		return
	var header := f.get_csv_line()
	_expect(header == PackedStringArray(["keys", "en", "ko", "ja"]), "strings.csv header is keys,en,ko,ja")
	var fonts: Array[Font] = [UWPalette.font_print(), UWPalette.font_print_bold(), UWPalette.font_hand()]
	var keys := {}
	var rows := 0
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() == 1 and row[0] == "":
			continue # trailing newline
		_expect(row.size() == 4 and row[0] != "", "strings.csv row has key + 3 languages: %s" % [row])
		if row.size() != 4:
			continue
		keys[row[0]] = true
		rows += 1
		for col in range(1, 4):
			var text: String = row[col]
			_expect(text != "", "'%s' has %s text" % [row[0], header[col]])
			_expect(
				text.count("%d") == row[0].count("%d") and text.count("%s") == row[0].count("%s"),
				"'%s' keeps its placeholders in %s" % [row[0], header[col]]
			)
			for font in fonts:
				var missing := ""
				for ch in text:
					if ch != " " and not _font_draws(font, ch.unicode_at(0)):
						missing += ch
				_expect(missing == "", "%s font draws '%s' (%s); missing: %s" % [font.get_font_name(), row[0], header[col], missing])
	_expect(rows >= 50, "strings.csv has the full string table (%d rows)" % rows)

	# Every literal tr("...") key in the scripts must exist, or that text silently stays English.
	var re := RegEx.create_from_string(r'\btr\("((?:[^"\\]|\\.)*)"\)')
	for path in ["res://scripts/ui/broadcast_hud.gd", "res://scripts/arena/arena_match.gd", "res://scripts/ui/memorize_lab_3d.gd", "res://scripts/ui/challenge_keypad.gd"]:
		for m in re.search_all(FileAccess.get_file_as_string(path)):
			var key := m.get_string(1)
			_expect(keys.has(key), "tr key in %s exists in strings.csv: %s" % [path.get_file(), key])
	for ck in ["Binary Operator", "Sequence", "Modular Arithmetic", "Quick Proof", "Evaluate the expression:", "Find the next term:", "Find the remainder (0 to m − 1):", "Solve for the integer x:"]:
		_expect(keys.has(ck), "ChallengeBank key exists in strings.csv: %s" % ck)
	# Symbols the HUD writes outside the table (pivot arrows, Q.E.D. tombstone, 출발 hint).
	for font in fonts:
		for ch in "↑↓←→■°":
			_expect(_font_draws(font, ch.unicode_at(0)), "%s font draws %s" % [font.get_font_name(), ch])

	for loc in ["ko", "ja"]:
		TranslationServer.set_locale(loc)
		_expect(tr("Memorize your fleet.") != "Memorize your fleet.", "%s translation is loaded" % loc)
	TranslationServer.set_locale("en")
	_expect(tr("Memorize your fleet.") == "Memorize your fleet.", "en returns the source text")


func _font_draws(font: Font, code: int) -> bool:
	if font.has_char(code):
		return true
	for fb in font.fallbacks:
		if fb.has_char(code):
			return true
	return false
