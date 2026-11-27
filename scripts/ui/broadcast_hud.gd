class_name BroadcastHUD
extends CanvasLayer

signal die_selected(die_idx: int)
signal dir_requested(dir: Vector2i)
signal undo_requested()
signal roll_requested()
signal lock_in_memorize_requested()
signal toggle_practice_faces_requested()
signal toggle_bot_mode_requested()
signal perk_requested(perk: int)
signal pivot_dir_requested(dir: Vector2i)
signal skip_reaction_requested()
signal challenge_test_resolved(correct: bool)
signal next_round_requested()
signal restart_match_requested()

var _arrow_tex: Texture2D
var _bust_tex: Texture2D

var _unit_tag_lbl: Label
var _bust_rect: TextureRect
var _arrow_hbox: HBoxContainer
var _roll_btn: Button
var _roll_ko_lbl: Label
var _roll_sub_lbl: Label
var _step_ko_lbl: Label
var _step_sub_lbl: Label
var _timer_lbl: Label

var _red_score_lbl: Label
var _blue_score_lbl: Label
var _round_lbl: Label
var _status_lbl: Label

var _die_btns: Array[Button] = []
var _perk_btns: Array[Button] = []
var _faces_btn: Button
var _bot_btn: Button

var _phase_banner: PanelContainer
var _banner_title: Label
var _banner_sub: Label
var _banner_actions: HBoxContainer


func _ready() -> void:
	_arrow_tex = load("res://assets/icons/arrow_right.svg")
	_bust_tex = load("res://assets/icons/contestant_bust.svg")
	_build_hud()


func _build_hud() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# =========================================================================
	# TOP UNIVERSITY WAR SCHEMATIC HEADER (Ref Image 1 Composition)
	# =========================================================================
	var top_anchor := MarginContainer.new()
	top_anchor.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_anchor.add_theme_constant_override("margin_left", 370)
	top_anchor.add_theme_constant_override("margin_right", 370)
	top_anchor.add_theme_constant_override("margin_top", 38)
	top_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top_anchor)

	var header_row := HBoxContainer.new()
	header_row.alignment = BoxContainer.ALIGNMENT_CENTER
	header_row.add_theme_constant_override("separation", 36)
	header_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_anchor.add_child(header_row)

	# 1. Left Contestant Dashed Box + Speech-Bubble Arrow Ribbon
	var left_cluster := HBoxContainer.new()
	left_cluster.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_cluster.alignment = BoxContainer.ALIGNMENT_BEGIN
	left_cluster.add_theme_constant_override("separation", 6)
	left_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_row.add_child(left_cluster)

	var contestant_dashed := DashedFrame.new(18, 10)
	contestant_dashed.custom_minimum_size = Vector2(132, 118)
	left_cluster.add_child(contestant_dashed)

	var c_vbox := VBoxContainer.new()
	c_vbox.alignment = BoxContainer.ALIGNMENT_END
	c_vbox.add_theme_constant_override("separation", 2)
	contestant_dashed.add_child(c_vbox)

	_unit_tag_lbl = Label.new()
	_unit_tag_lbl.text = "R1 · RED"
	_unit_tag_lbl.add_theme_font_size_override("font_size", 13)
	_unit_tag_lbl.add_theme_color_override("font_color", UWPalette.FLEET_CRIMSON)
	_unit_tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c_vbox.add_child(_unit_tag_lbl)

	_bust_rect = TextureRect.new()
	_bust_rect.texture = _bust_tex
	_bust_rect.custom_minimum_size = Vector2(64, 74)
	_bust_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bust_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_bust_rect.modulate = UWPalette.INK_PRIMARY
	c_vbox.add_child(_bust_rect)

	var bubble_align := VBoxContainer.new()
	bubble_align.alignment = BoxContainer.ALIGNMENT_BEGIN
	bubble_align.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_cluster.add_child(bubble_align)

	var speech := SpeechBubble.new()
	speech.custom_minimum_size = Vector2(210, 58)
	bubble_align.add_child(speech)

	_arrow_hbox = HBoxContainer.new()
	_arrow_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_arrow_hbox.add_theme_constant_override("separation", 10)
	speech.add_child(_arrow_hbox)

	# 2. Center Origin Pedestal: 출발 / ROLL
	var center_col := VBoxContainer.new()
	center_col.alignment = BoxContainer.ALIGNMENT_END
	header_row.add_child(center_col)

	_roll_btn = Button.new()
	_roll_btn.custom_minimum_size = Vector2(104, 86)
	_roll_btn.focus_mode = Control.FOCUS_NONE
	_roll_btn.pressed.connect(func() -> void: roll_requested.emit())
	center_col.add_child(_roll_btn)

	var r_vbox := VBoxContainer.new()
	r_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	r_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	r_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_roll_btn.add_child(r_vbox)

	_roll_ko_lbl = Label.new()
	_roll_ko_lbl.text = "출발"
	_roll_ko_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_roll_ko_lbl.add_theme_font_size_override("font_size", 24)
	_roll_ko_lbl.add_theme_color_override("font_color", UWPalette.INK_PRIMARY)
	r_vbox.add_child(_roll_ko_lbl)

	_roll_sub_lbl = Label.new()
	_roll_sub_lbl.text = "0/3 STEPS"
	_roll_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_roll_sub_lbl.add_theme_font_size_override("font_size", 11)
	_roll_sub_lbl.add_theme_color_override("font_color", UWPalette.INK_TECHNICAL)
	r_vbox.add_child(_roll_sub_lbl)

	# 3. Right Step Callout Dashed Box ([3]칸 이동)
	var right_cluster := HBoxContainer.new()
	right_cluster.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_cluster.alignment = BoxContainer.ALIGNMENT_END
	right_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_row.add_child(right_cluster)

	var step_dashed := DashedFrame.new(22, 12)
	step_dashed.custom_minimum_size = Vector2(228, 118)
	right_cluster.add_child(step_dashed)

	var s_vbox := VBoxContainer.new()
	s_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	s_vbox.add_theme_constant_override("separation", 4)
	step_dashed.add_child(s_vbox)

	_step_ko_lbl = Label.new()
	_step_ko_lbl.text = "[3]칸 이동"
	_step_ko_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_step_ko_lbl.add_theme_font_size_override("font_size", 26)
	_step_ko_lbl.add_theme_color_override("font_color", UWPalette.INK_PRIMARY)
	s_vbox.add_child(_step_ko_lbl)

	_step_sub_lbl = Label.new()
	_step_sub_lbl.text = "EXACTLY 3 STEPS"
	_step_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_step_sub_lbl.add_theme_font_size_override("font_size", 12)
	_step_sub_lbl.add_theme_color_override("font_color", UWPalette.INK_TECHNICAL)
	s_vbox.add_child(_step_sub_lbl)

	_timer_lbl = Label.new()
	_timer_lbl.text = "25.0s"
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_lbl.add_theme_font_size_override("font_size", 14)
	_timer_lbl.add_theme_color_override("font_color", UWPalette.INK_PRIMARY)
	s_vbox.add_child(_timer_lbl)

	# =========================================================================
	# FLOATING PHASE / MODAL BANNER (Memorize Lock-In, Challenge, Reaction, Win)
	# =========================================================================
	_phase_banner = PanelContainer.new()
	_phase_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_phase_banner.offset_left = -360
	_phase_banner.offset_right = 360
	_phase_banner.offset_top = 154
	_phase_banner.offset_bottom = 248
	_phase_banner.add_theme_stylebox_override(
		"panel", UWPalette.make_box(Color(0.07, 0.08, 0.12, 0.95), UWPalette.CHALLENGE_GOLD, 2, 10, 18, 12)
	)
	_phase_banner.visible = false
	root.add_child(_phase_banner)

	var b_vbox := VBoxContainer.new()
	b_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	b_vbox.add_theme_constant_override("separation", 6)
	_phase_banner.add_child(b_vbox)

	_banner_title = Label.new()
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_title.add_theme_font_size_override("font_size", 17)
	_banner_title.add_theme_color_override("font_color", UWPalette.PAPER_WHITE)
	b_vbox.add_child(_banner_title)

	_banner_sub = Label.new()
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub.add_theme_font_size_override("font_size", 13)
	_banner_sub.add_theme_color_override("font_color", Color("#CBD5E1"))
	b_vbox.add_child(_banner_sub)

	_banner_actions = HBoxContainer.new()
	_banner_actions.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner_actions.add_theme_constant_override("separation", 10)
	b_vbox.add_child(_banner_actions)

	# =========================================================================
	# BOTTOM BROADCAST COMMAND & SCORE BAR
	# =========================================================================
	var bot_margin := MarginContainer.new()
	bot_margin.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bot_margin.add_theme_constant_override("margin_left", 160)
	bot_margin.add_theme_constant_override("margin_right", 160)
	bot_margin.add_theme_constant_override("margin_bottom", 18)
	root.add_child(bot_margin)

	var bot_panel := PanelContainer.new()
	bot_panel.add_theme_stylebox_override(
		"panel", UWPalette.make_box(Color(1.0, 1.0, 1.0, 0.90), UWPalette.INK_PRIMARY, 2, 12, 18, 10)
	)
	bot_margin.add_child(bot_panel)

	var bot_hbox := HBoxContainer.new()
	bot_hbox.add_theme_constant_override("separation", 16)
	bot_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_panel.add_child(bot_hbox)

	# Fleet Selector Buttons (D1, D2, D3)
	for i in range(MatchState.FLEET_SIZE):
		var fb := _make_chip_button("R%d" % [i + 1])
		var idx := i
		fb.pressed.connect(func() -> void: die_selected.emit(idx))
		bot_hbox.add_child(fb)
		_die_btns.append(fb)

	# Perk Slots (2 max)
	for s in range(PerkSystem.MAX_SLOTS):
		var pb := _make_chip_button("[--]")
		pb.disabled = true
		bot_hbox.add_child(pb)
		_perk_btns.append(pb)

	# Live Status Message
	_status_lbl = Label.new()
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 14)
	_status_lbl.add_theme_color_override("font_color", UWPalette.INK_PRIMARY)
	_status_lbl.text = "Queue steps with WASD / Arrows or click glowing 3D slabs."
	bot_hbox.add_child(_status_lbl)

	# Tactile Step D-Pad + Undo
	var dirs_meta := [
		{"txt": "↑", "d": DiceState.DIR_NORTH},
		{"txt": "↓", "d": DiceState.DIR_SOUTH},
		{"txt": "←", "d": DiceState.DIR_WEST},
		{"txt": "→", "d": DiceState.DIR_EAST},
	]
	for item in dirs_meta:
		var db := _make_chip_button(item["txt"])
		var d_vec: Vector2i = item["d"]
		db.pressed.connect(func() -> void: dir_requested.emit(d_vec))
		bot_hbox.add_child(db)

	var undo_btn := _make_chip_button("Undo")
	undo_btn.pressed.connect(func() -> void: undo_requested.emit())
	bot_hbox.add_child(undo_btn)

	_faces_btn = _make_chip_button("Faces: Shown (Tab)")
	_faces_btn.pressed.connect(func() -> void: toggle_practice_faces_requested.emit())
	bot_hbox.add_child(_faces_btn)

	_bot_btn = _make_chip_button("Mode: vs Bot")
	_bot_btn.pressed.connect(func() -> void: toggle_bot_mode_requested.emit())
	bot_hbox.add_child(_bot_btn)

	# Score & Round Readout
	var score_box := HBoxContainer.new()
	score_box.add_theme_constant_override("separation", 10)
	bot_hbox.add_child(score_box)

	_round_lbl = Label.new()
	_round_lbl.add_theme_font_size_override("font_size", 13)
	_round_lbl.add_theme_color_override("font_color", UWPalette.INK_TECHNICAL)
	score_box.add_child(_round_lbl)

	_red_score_lbl = Label.new()
	_red_score_lbl.add_theme_font_size_override("font_size", 15)
	_red_score_lbl.add_theme_color_override("font_color", UWPalette.FLEET_CRIMSON)
	score_box.add_child(_red_score_lbl)

	_blue_score_lbl = Label.new()
	_blue_score_lbl.add_theme_font_size_override("font_size", 15)
	_blue_score_lbl.add_theme_color_override("font_color", UWPalette.FLEET_COBALT)
	score_box.add_child(_blue_score_lbl)


func _make_chip_button(txt: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", UWPalette.INK_PRIMARY)
	b.add_theme_color_override("font_hover_color", UWPalette.INK_PRIMARY)
	b.add_theme_color_override("font_pressed_color", UWPalette.PAPER_WHITE)
	b.add_theme_color_override("font_disabled_color", Color("#94A3B8"))
	b.add_theme_stylebox_override("normal", UWPalette.make_box(UWPalette.PAPER_WHITE, UWPalette.INK_PRIMARY, 2, 7, 10, 6))
	b.add_theme_stylebox_override("hover", UWPalette.make_box(Color("#EEF2F6"), UWPalette.INK_PRIMARY, 2, 7, 10, 6))
	b.add_theme_stylebox_override("pressed", UWPalette.make_box(UWPalette.INK_PRIMARY, UWPalette.INK_PRIMARY, 2, 7, 10, 6))
	b.add_theme_stylebox_override("disabled", UWPalette.make_box(Color("#F1F5F9"), Color("#CBD5E1"), 1, 7, 10, 6))
	return b


func refresh_all(
	match_state: MatchState,
	practice_faces: bool,
	vs_bot: bool,
	time_left: float,
	status_msg: String,
	is_animating: bool
) -> void:
	var p := match_state.active_player
	var prefix := "R" if p == 0 else "B"
	var team_name := "RED" if p == 0 else "BLUE"
	var team_col := UWPalette.FLEET_CRIMSON if p == 0 else UWPalette.FLEET_COBALT

	_unit_tag_lbl.text = "%s%d · %s" % [prefix, match_state.selected_die_idx + 1, team_name]
	_unit_tag_lbl.add_theme_color_override("font_color", team_col)

	_step_ko_lbl.text = "[%d]칸 이동" % match_state.required_steps
	_step_sub_lbl.text = "EXACTLY %d STEPS" % match_state.required_steps
	_timer_lbl.text = "%.1fs" % maxf(0.0, time_left)

	_rebuild_speech_arrows(match_state.queued_dirs, match_state.required_steps, team_col)

	var ready_to_roll := (
		match_state.phase == MatchState.Phase.SELECT_AND_PATH
		and not is_animating
		and match_state.queued_dirs.size() == match_state.required_steps
	)
	_roll_btn.disabled = not ready_to_roll
	if ready_to_roll:
		_roll_btn.add_theme_stylebox_override(
			"normal", UWPalette.make_box(UWPalette.LEGAL_MINT, Color("#052E16"), 3, 4, 10, 6)
		)
		_roll_btn.add_theme_stylebox_override(
			"hover", UWPalette.make_box(Color("#34D399"), Color("#052E16"), 3, 4, 10, 6)
		)
		_roll_ko_lbl.add_theme_color_override("font_color", Color("#052E16"))
		_roll_sub_lbl.text = "ROLL NOW"
		_roll_sub_lbl.add_theme_color_override("font_color", Color("#052E16"))
	else:
		var neutral := UWPalette.make_box(UWPalette.PAPER_WHITE, UWPalette.INK_PRIMARY, 2, 4, 10, 6)
		_roll_btn.add_theme_stylebox_override("normal", neutral)
		_roll_btn.add_theme_stylebox_override("disabled", neutral)
		_roll_ko_lbl.add_theme_color_override("font_color", UWPalette.INK_PRIMARY)
		_roll_sub_lbl.text = "%d/%d STEPS" % [match_state.queued_dirs.size(), match_state.required_steps]
		_roll_sub_lbl.add_theme_color_override("font_color", UWPalette.INK_TECHNICAL)

	# Fleet buttons
	var movable := match_state.get_movable_dice_indices(p, match_state.required_steps)
	for i in range(MatchState.FLEET_SIZE):
		var btn := _die_btns[i]
		var locked := not movable.has(i)
		btn.text = "%s%d%s" % [prefix, i + 1, " [X]" if locked else ""]
		btn.disabled = is_animating or match_state.phase != MatchState.Phase.SELECT_AND_PATH or locked
		if i == match_state.selected_die_idx and not locked:
			btn.add_theme_stylebox_override("normal", UWPalette.make_box(team_col, UWPalette.INK_PRIMARY, 2, 7, 10, 6))
			btn.add_theme_color_override("font_color", UWPalette.PAPER_WHITE)
		else:
			btn.add_theme_stylebox_override("normal", UWPalette.make_box(UWPalette.PAPER_WHITE, UWPalette.INK_PRIMARY, 2, 7, 10, 6))
			btn.add_theme_color_override("font_color", UWPalette.INK_PRIMARY)

	# Perk buttons
	var held: Array[int] = match_state.perks[p]
	for s in range(PerkSystem.MAX_SLOTS):
		var pb := _perk_btns[s]
		for conn in pb.pressed.get_connections():
			pb.pressed.disconnect(conn["callable"])
		if s < held.size():
			var pk: int = held[s]
			pb.text = "[%s]" % PerkSystem.code(pk)
			var usable_now := (
				not is_animating
				and (
					(match_state.phase == MatchState.Phase.SELECT_AND_PATH and PerkSystem.is_pre_move(pk))
					or (match_state.phase == MatchState.Phase.REACTION_WINDOW and pk == PerkSystem.Perk.SHIELD)
				)
			)
			pb.disabled = not usable_now
			pb.pressed.connect(func() -> void: perk_requested.emit(pk))
		else:
			pb.text = "[--]"
			pb.disabled = true

	_faces_btn.text = "Faces: Shown (Tab)" if practice_faces else "Faces: Blind (Tab)"
	_bot_btn.text = "Mode: vs Bot" if vs_bot else "Mode: Local 2P"
	_status_lbl.text = status_msg

	_round_lbl.text = "R%d/5 (%d-%d)" % [match_state.round_number, match_state.round_wins[0], match_state.round_wins[1]]
	_red_score_lbl.text = "RED %+d" % match_state.scores[0]
	_blue_score_lbl.text = "BLUE %+d" % match_state.scores[1]

	_refresh_phase_banner(match_state, is_animating)


func _rebuild_speech_arrows(queued: Array[Vector2i], req: int, arrow_col: Color) -> void:
	for child in _arrow_hbox.get_children():
		child.queue_free()

	for i in range(req):
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(30, 30)
		if i < queued.size():
			slot.add_theme_stylebox_override("panel", UWPalette.make_box(Color("#FFF1F2"), UWPalette.INK_PRIMARY, 1, 6, 4, 4))
			var holder := Control.new()
			holder.custom_minimum_size = Vector2(22, 22)
			slot.add_child(holder)

			var tex_r := TextureRect.new()
			tex_r.texture = _arrow_tex
			tex_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tex_r.size = Vector2(20, 20)
			tex_r.position = Vector2(1, 1)
			tex_r.pivot_offset = Vector2(10, 10)
			tex_r.modulate = arrow_col
			var d := queued[i]
			if d == DiceState.DIR_SOUTH:
				tex_r.rotation_degrees = 90.0
			elif d == DiceState.DIR_WEST:
				tex_r.rotation_degrees = 180.0
			elif d == DiceState.DIR_NORTH:
				tex_r.rotation_degrees = -90.0
			holder.add_child(tex_r)
		else:
			slot.add_theme_stylebox_override("panel", UWPalette.make_box(Color("#F1F5F9"), Color("#CBD5E1"), 1, 6, 4, 4))
			var num := Label.new()
			num.text = str(i + 1)
			num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			num.add_theme_font_size_override("font_size", 12)
			num.add_theme_color_override("font_color", Color("#94A3B8"))
			slot.add_child(num)
		_arrow_hbox.add_child(slot)


func _refresh_phase_banner(match_state: MatchState, is_animating: bool) -> void:
	for c in _banner_actions.get_children():
		c.queue_free()

	if is_animating or match_state.phase == MatchState.Phase.SELECT_AND_PATH:
		_phase_banner.visible = false
		return

	_phase_banner.visible = true
	match match_state.phase:
		MatchState.Phase.MEMORIZE:
			var cfg := match_state.get_round_config()
			_banner_title.text = "ROUND %d: %s — MEMORIZE FLEET NETS" % [match_state.round_number, str(cfg["name"]).to_upper()]
			_banner_sub.text = "Inspect the 3D cube faces below before blind lockdown begins (3D Net Fold Lab arrives in M3)."
			var start_b := _make_chip_button("LOCK IN & START ROUND (Space)")
			start_b.pressed.connect(func() -> void: lock_in_memorize_requested.emit())
			_banner_actions.add_child(start_b)

		MatchState.Phase.CHALLENGE_LOCKDOWN:
			_banner_title.text = "⋄ CHALLENGE CELL TRIGGERED"
			_banner_sub.text = "Full 15.0s University War Keypad arrives in M3 — pick outcome to test Perk flow:"
			var win_b := _make_chip_button("Solve Proof (+1 Perk)")
			win_b.pressed.connect(func() -> void: challenge_test_resolved.emit(true))
			var fail_b := _make_chip_button("Miss Proof (Opponent Steals)")
			fail_b.pressed.connect(func() -> void: challenge_test_resolved.emit(false))
			_banner_actions.add_child(win_b)
			_banner_actions.add_child(fail_b)

		MatchState.Phase.REACTION_WINDOW:
			_banner_title.text = "LANDING REACTION WINDOW"
			_banner_sub.text = "Use [SH] Shield or tip 90° with [PV] Pivot before score locks:"
			var held: Array[int] = match_state.perks[match_state.active_player]
			if held.has(PerkSystem.Perk.SHIELD):
				var sh_b := _make_chip_button("Activate [SH] Shield")
				sh_b.pressed.connect(func() -> void: perk_requested.emit(PerkSystem.Perk.SHIELD))
				_banner_actions.add_child(sh_b)
			if held.has(PerkSystem.Perk.PIVOT):
				for item in [
					{"t": "Pivot ↑", "d": DiceState.DIR_NORTH},
					{"t": "Pivot ↓", "d": DiceState.DIR_SOUTH},
					{"t": "Pivot ←", "d": DiceState.DIR_WEST},
					{"t": "Pivot →", "d": DiceState.DIR_EAST},
				]:
					var pv_b := _make_chip_button(item["t"])
					var d_vec: Vector2i = item["d"]
					pv_b.pressed.connect(func() -> void: pivot_dir_requested.emit(d_vec))
					_banner_actions.add_child(pv_b)
			var pass_b := _make_chip_button("Lock Score")
			pass_b.pressed.connect(func() -> void: skip_reaction_requested.emit())
			_banner_actions.add_child(pass_b)

		MatchState.Phase.ROUND_OVER:
			var w_str := "RED FLEET" if match_state.last_round_winner == 0 else "BLUE FLEET"
			_banner_title.text = "ROUND %d WON BY %s!" % [match_state.round_number, w_str]
			_banner_sub.text = "Series Score: RED %d — %d BLUE (First to 3 wins)" % [match_state.round_wins[0], match_state.round_wins[1]]
			var nxt_b := _make_chip_button("Next Round (Enter)")
			nxt_b.pressed.connect(func() -> void: next_round_requested.emit())
			_banner_actions.add_child(nxt_b)

		MatchState.Phase.MATCH_OVER:
			var mw_str := "RED FLEET" if match_state.match_winner == 0 else "BLUE FLEET"
			_banner_title.text = "Q.E.D. — MATCH VICTORY: %s!" % mw_str
			_banner_sub.text = "Final Series: RED %d — %d BLUE" % [match_state.round_wins[0], match_state.round_wins[1]]
			var rst_b := _make_chip_button("New Match")
			rst_b.pressed.connect(func() -> void: restart_match_requested.emit())
			_banner_actions.add_child(rst_b)
