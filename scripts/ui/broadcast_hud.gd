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
var _chulbal_tex: Texture2D
var _kan_idong_tex: Texture2D
var _font_disp: Font
var _font_mono: Font

var _unit_tag_lbl: Label
var _bust_rect: TextureRect
var _arrow_hbox: HBoxContainer
var _roll_btn: Button
var _chulbal_rect: TextureRect
var _roll_sub_lbl: Label
var _step_num_lbl: Label
var _kan_rect: TextureRect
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
	_chulbal_tex = load("res://assets/icons/ko_chulbal.svg")
	_kan_idong_tex = load("res://assets/icons/ko_kan_idong.svg")
	_font_disp = UWPalette.font_display()
	_font_mono = UWPalette.font_mono()
	_build_hud()


func _style_label(lbl: Label, font: Font, px: int, col: Color) -> void:
	if font != null:
		lbl.add_theme_font_override("font", font)
	lbl.add_theme_font_size_override("font_size", px)
	lbl.add_theme_color_override("font_color", col)


func _build_hud() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# =========================================================================
	# TOP UNIVERSITY WAR SCHEMATIC DIAGRAM (Ref Image 1 Architectural Framing)
	# =========================================================================
	var top_anchor := MarginContainer.new()
	top_anchor.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_anchor.add_theme_constant_override("margin_left", 380)
	top_anchor.add_theme_constant_override("margin_right", 380)
	top_anchor.add_theme_constant_override("margin_top", 34)
	top_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top_anchor)

	var header_row := HBoxContainer.new()
	header_row.alignment = BoxContainer.ALIGNMENT_CENTER
	header_row.add_theme_constant_override("separation", 32)
	header_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_anchor.add_child(header_row)

	# 1. Left Contestant Dashed Box + Speech-Bubble Arrow Ribbon
	var left_cluster := HBoxContainer.new()
	left_cluster.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_cluster.alignment = BoxContainer.ALIGNMENT_BEGIN
	left_cluster.add_theme_constant_override("separation", 6)
	left_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_row.add_child(left_cluster)

	var contestant_dashed := DashedFrame.new(16, 10)
	contestant_dashed.fill_color = Color(1.0, 1.0, 1.0, 0.22)
	contestant_dashed.custom_minimum_size = Vector2(128, 114)
	left_cluster.add_child(contestant_dashed)

	var c_vbox := VBoxContainer.new()
	c_vbox.alignment = BoxContainer.ALIGNMENT_END
	c_vbox.add_theme_constant_override("separation", 4)
	contestant_dashed.add_child(c_vbox)

	_unit_tag_lbl = Label.new()
	_unit_tag_lbl.text = "RED · I"
	_style_label(_unit_tag_lbl, _font_mono, 12, UWPalette.FLEET_CRIMSON)
	_unit_tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c_vbox.add_child(_unit_tag_lbl)

	_bust_rect = TextureRect.new()
	_bust_rect.texture = _bust_tex
	_bust_rect.custom_minimum_size = Vector2(60, 70)
	_bust_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bust_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_bust_rect.modulate = UWPalette.INK_PRIMARY
	c_vbox.add_child(_bust_rect)

	var bubble_align := VBoxContainer.new()
	bubble_align.alignment = BoxContainer.ALIGNMENT_BEGIN
	bubble_align.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_cluster.add_child(bubble_align)

	var speech := SpeechBubble.new()
	speech.custom_minimum_size = Vector2(204, 54)
	bubble_align.add_child(speech)

	_arrow_hbox = HBoxContainer.new()
	_arrow_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_arrow_hbox.add_theme_constant_override("separation", 10)
	speech.add_child(_arrow_hbox)

	# 2. Center Origin Pedestal: 출발 (Crisp Vector Hangul + Tabular Sub-status)
	var center_col := VBoxContainer.new()
	center_col.alignment = BoxContainer.ALIGNMENT_END
	header_row.add_child(center_col)

	_roll_btn = Button.new()
	_roll_btn.custom_minimum_size = Vector2(102, 84)
	_roll_btn.focus_mode = Control.FOCUS_NONE
	_roll_btn.pressed.connect(func() -> void: roll_requested.emit())
	center_col.add_child(_roll_btn)

	var r_vbox := VBoxContainer.new()
	r_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	r_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	r_vbox.add_theme_constant_override("separation", 4)
	r_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_roll_btn.add_child(r_vbox)

	_chulbal_rect = TextureRect.new()
	_chulbal_rect.texture = _chulbal_tex
	_chulbal_rect.custom_minimum_size = Vector2(66, 26)
	_chulbal_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_chulbal_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_chulbal_rect.modulate = UWPalette.INK_PRIMARY
	r_vbox.add_child(_chulbal_rect)

	_roll_sub_lbl = Label.new()
	_roll_sub_lbl.text = "0 / 3"
	_roll_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_roll_sub_lbl, _font_mono, 11, UWPalette.INK_TECHNICAL)
	r_vbox.add_child(_roll_sub_lbl)

	# 3. Right Step Callout Dashed Box ([3]칸 이동)
	var right_cluster := HBoxContainer.new()
	right_cluster.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_cluster.alignment = BoxContainer.ALIGNMENT_END
	right_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_row.add_child(right_cluster)

	var step_dashed := DashedFrame.new(20, 12)
	step_dashed.fill_color = Color(1.0, 1.0, 1.0, 0.22)
	step_dashed.custom_minimum_size = Vector2(216, 114)
	right_cluster.add_child(step_dashed)

	var s_vbox := VBoxContainer.new()
	s_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	s_vbox.add_theme_constant_override("separation", 6)
	step_dashed.add_child(s_vbox)

	var ko_row := HBoxContainer.new()
	ko_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ko_row.add_theme_constant_override("separation", 6)
	s_vbox.add_child(ko_row)

	_step_num_lbl = Label.new()
	_step_num_lbl.text = "[3]"
	_style_label(_step_num_lbl, _font_mono, 23, UWPalette.INK_PRIMARY)
	ko_row.add_child(_step_num_lbl)

	_kan_rect = TextureRect.new()
	_kan_rect.texture = _kan_idong_tex
	_kan_rect.custom_minimum_size = Vector2(88, 26)
	_kan_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_kan_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_kan_rect.modulate = UWPalette.INK_PRIMARY
	ko_row.add_child(_kan_rect)

	_timer_lbl = Label.new()
	_timer_lbl.text = "25.0s"
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_timer_lbl, _font_mono, 13, UWPalette.INK_TECHNICAL)
	s_vbox.add_child(_timer_lbl)

	# =========================================================================
	# FLOATING PHASE BANNER (Memorize, Challenge, Reaction, Victory)
	# =========================================================================
	_phase_banner = PanelContainer.new()
	_phase_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_phase_banner.offset_left = -340
	_phase_banner.offset_right = 340
	_phase_banner.offset_top = 158
	_phase_banner.offset_bottom = 248
	_phase_banner.add_theme_stylebox_override(
		"panel", UWPalette.make_box(Color(0.07, 0.08, 0.11, 0.96), UWPalette.CHALLENGE_GOLD, 2, 8, 18, 12)
	)
	_phase_banner.visible = false
	root.add_child(_phase_banner)

	var b_vbox := VBoxContainer.new()
	b_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	b_vbox.add_theme_constant_override("separation", 6)
	_phase_banner.add_child(b_vbox)

	_banner_title = Label.new()
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_banner_title, _font_disp, 16, UWPalette.PAPER_WHITE)
	b_vbox.add_child(_banner_title)

	_banner_sub = Label.new()
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_banner_sub, _font_disp, 12, Color("#CBD5E1"))
	b_vbox.add_child(_banner_sub)

	_banner_actions = HBoxContainer.new()
	_banner_actions.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner_actions.add_theme_constant_override("separation", 10)
	b_vbox.add_child(_banner_actions)

	# =========================================================================
	# QUIET ARCHITECTURAL BROADCAST LOWER-THIRD (Replaces 11-Button Debug Soup)
	# =========================================================================
	var bot_margin := MarginContainer.new()
	bot_margin.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bot_margin.add_theme_constant_override("margin_left", 42)
	bot_margin.add_theme_constant_override("margin_right", 42)
	bot_margin.add_theme_constant_override("margin_bottom", 20)
	bot_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bot_margin)

	var bot_row := HBoxContainer.new()
	bot_row.add_theme_constant_override("separation", 18)
	bot_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_margin.add_child(bot_row)

	# Left Plaque: Match Scoreboard & Perks
	var score_plaque := PanelContainer.new()
	score_plaque.add_theme_stylebox_override(
		"panel", UWPalette.make_box(Color(0.08, 0.09, 0.12, 0.92), Color("#2A3142"), 1, 6, 14, 8)
	)
	bot_row.add_child(score_plaque)

	var sp_hbox := HBoxContainer.new()
	sp_hbox.add_theme_constant_override("separation", 14)
	score_plaque.add_child(sp_hbox)

	_round_lbl = Label.new()
	_style_label(_round_lbl, _font_mono, 12, Color("#94A3B8"))
	sp_hbox.add_child(_round_lbl)

	_red_score_lbl = Label.new()
	_style_label(_red_score_lbl, _font_mono, 14, Color("#FB7185"))
	sp_hbox.add_child(_red_score_lbl)

	_blue_score_lbl = Label.new()
	_style_label(_blue_score_lbl, _font_mono, 14, Color("#60A5FA"))
	sp_hbox.add_child(_blue_score_lbl)

	for s in range(PerkSystem.MAX_SLOTS):
		var pb := _make_dark_key("[·]")
		pb.disabled = true
		sp_hbox.add_child(pb)
		_perk_btns.append(pb)

	# Center Quiet Studio Telemetry Line
	var center_spacer := MarginContainer.new()
	center_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_row.add_child(center_spacer)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_label(_status_lbl, _font_disp, 13, Color("#333B4D"))
	center_spacer.add_child(_status_lbl)

	# Right Plaque: Compact Fleet Unit Tabs + Undo + View Switch
	var ctrl_plaque := PanelContainer.new()
	ctrl_plaque.add_theme_stylebox_override(
		"panel", UWPalette.make_box(Color(0.08, 0.09, 0.12, 0.92), Color("#2A3142"), 1, 6, 12, 8)
	)
	bot_row.add_child(ctrl_plaque)

	var cp_hbox := HBoxContainer.new()
	cp_hbox.add_theme_constant_override("separation", 6)
	ctrl_plaque.add_child(cp_hbox)

	var numerals := ["I", "II", "III"]
	for i in range(MatchState.FLEET_SIZE):
		var fb := _make_dark_key(numerals[i])
		var idx := i
		fb.pressed.connect(func() -> void: die_selected.emit(idx))
		cp_hbox.add_child(fb)
		_die_btns.append(fb)

	var undo_btn := _make_dark_key("UNDO")
	undo_btn.pressed.connect(func() -> void: undo_requested.emit())
	cp_hbox.add_child(undo_btn)

	_faces_btn = _make_dark_key("BLIND [TAB]")
	_faces_btn.pressed.connect(func() -> void: toggle_practice_faces_requested.emit())
	cp_hbox.add_child(_faces_btn)

	_bot_btn = _make_dark_key("VS BOT")
	_bot_btn.pressed.connect(func() -> void: toggle_bot_mode_requested.emit())
	cp_hbox.add_child(_bot_btn)


func _make_dark_key(txt: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	if _font_mono != null:
		b.add_theme_font_override("font", _font_mono)
	b.add_theme_font_size_override("font_size", 11)
	b.add_theme_color_override("font_color", Color("#E2E8F0"))
	b.add_theme_color_override("font_hover_color", UWPalette.PAPER_WHITE)
	b.add_theme_color_override("font_pressed_color", UWPalette.INK_PRIMARY)
	b.add_theme_color_override("font_disabled_color", Color("#475569"))
	b.add_theme_stylebox_override("normal", UWPalette.make_box(Color("#1A1F2B"), Color("#333C4F"), 1, 4, 9, 5))
	b.add_theme_stylebox_override("hover", UWPalette.make_box(Color("#272E40"), Color("#64748B"), 1, 4, 9, 5))
	b.add_theme_stylebox_override("pressed", UWPalette.make_box(UWPalette.PAPER_WHITE, UWPalette.PAPER_WHITE, 1, 4, 9, 5))
	b.add_theme_stylebox_override("disabled", UWPalette.make_box(Color("#12161F"), Color("#1E2433"), 1, 4, 9, 5))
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
	var numerals := ["I", "II", "III"]
	var team_name := "RED" if p == 0 else "BLUE"
	var team_col := UWPalette.FLEET_CRIMSON if p == 0 else UWPalette.FLEET_COBALT

	_unit_tag_lbl.text = "%s · %s" % [team_name, numerals[match_state.selected_die_idx]]
	_unit_tag_lbl.add_theme_color_override("font_color", team_col)

	_step_num_lbl.text = "[%d]" % match_state.required_steps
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
			"normal", UWPalette.make_box(UWPalette.LEGAL_MINT, UWPalette.INK_PRIMARY, 2, 4, 10, 6)
		)
		_roll_btn.add_theme_stylebox_override(
			"hover", UWPalette.make_box(Color("#22C55E"), UWPalette.INK_PRIMARY, 2, 4, 10, 6)
		)
		_chulbal_rect.modulate = UWPalette.PAPER_WHITE
		_roll_sub_lbl.text = "COMMIT"
		_roll_sub_lbl.add_theme_color_override("font_color", UWPalette.PAPER_WHITE)
	else:
		var neutral := UWPalette.make_box(UWPalette.PAPER_WHITE, UWPalette.INK_PRIMARY, 2, 4, 10, 6)
		_roll_btn.add_theme_stylebox_override("normal", neutral)
		_roll_btn.add_theme_stylebox_override("disabled", neutral)
		_chulbal_rect.modulate = UWPalette.INK_PRIMARY
		_roll_sub_lbl.text = "%d / %d" % [match_state.queued_dirs.size(), match_state.required_steps]
		_roll_sub_lbl.add_theme_color_override("font_color", UWPalette.INK_TECHNICAL)

	var movable := match_state.get_movable_dice_indices(p, match_state.required_steps)
	for i in range(MatchState.FLEET_SIZE):
		var btn := _die_btns[i]
		var locked := not movable.has(i)
		btn.text = numerals[i]
		btn.disabled = is_animating or match_state.phase != MatchState.Phase.SELECT_AND_PATH or locked
		if i == match_state.selected_die_idx and not locked:
			btn.add_theme_stylebox_override("normal", UWPalette.make_box(team_col, UWPalette.PAPER_WHITE, 1, 4, 9, 5))
			btn.add_theme_color_override("font_color", UWPalette.PAPER_WHITE)
		else:
			btn.add_theme_stylebox_override("normal", UWPalette.make_box(Color("#1A1F2B"), Color("#333C4F"), 1, 4, 9, 5))
			btn.add_theme_color_override("font_color", Color("#E2E8F0"))

	var held: Array[int] = match_state.perks[p]
	for s in range(PerkSystem.MAX_SLOTS):
		var pb := _perk_btns[s]
		for conn in pb.pressed.get_connections():
			pb.pressed.disconnect(conn["callable"])
		if s < held.size():
			var pk: int = held[s]
			pb.text = PerkSystem.code(pk)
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
			pb.text = "·"
			pb.disabled = true

	_faces_btn.text = "FACES: ON" if practice_faces else "FACES: BLIND"
	_bot_btn.text = "VS BOT" if vs_bot else "LOCAL 2P"
	_status_lbl.text = status_msg

	_round_lbl.text = "R%d · %d-%d" % [match_state.round_number, match_state.round_wins[0], match_state.round_wins[1]]
	_red_score_lbl.text = "RED %+d" % match_state.scores[0]
	_blue_score_lbl.text = "BLU %+d" % match_state.scores[1]

	_refresh_phase_banner(match_state, is_animating)


func _rebuild_speech_arrows(queued: Array[Vector2i], req: int, arrow_col: Color) -> void:
	for child in _arrow_hbox.get_children():
		child.queue_free()

	for i in range(req):
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(28, 28)
		if i < queued.size():
			slot.add_theme_stylebox_override("panel", UWPalette.make_box(Color(1, 1, 1, 0), Color(0, 0, 0, 0), 0, 4, 2, 2))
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
			slot.add_theme_stylebox_override("panel", UWPalette.make_box(Color("#EEF1F6"), Color("#CBD5E1"), 1, 4, 2, 2))
			var num := Label.new()
			num.text = str(i + 1)
			num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_style_label(num, _font_mono, 11, Color("#94A3B8"))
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
			_banner_sub.text = "Study your fleet's 3D RPS cube orientations, then press SPACE to begin blind play."
			var start_b := _make_dark_key("LOCK IN [SPACE]")
			start_b.pressed.connect(func() -> void: lock_in_memorize_requested.emit())
			_banner_actions.add_child(start_b)

		MatchState.Phase.CHALLENGE_LOCKDOWN:
			_banner_title.text = "⋄ CHALLENGE LOCKDOWN TRIGGERED"
			_banner_sub.text = "15.0s Keypad arrives in M3 — resolve proof to test Perk grant:"
			var win_b := _make_dark_key("SOLVE (+1 PERK)")
			win_b.pressed.connect(func() -> void: challenge_test_resolved.emit(true))
			var fail_b := _make_dark_key("MISS (OPPONENT STEALS)")
			fail_b.pressed.connect(func() -> void: challenge_test_resolved.emit(false))
			_banner_actions.add_child(win_b)
			_banner_actions.add_child(fail_b)

		MatchState.Phase.REACTION_WINDOW:
			_banner_title.text = "LANDING REACTION WINDOW"
			_banner_sub.text = "Trigger [SH] Shield or tip 90° with [PV] Pivot before score locks:"
			var held: Array[int] = match_state.perks[match_state.active_player]
			if held.has(PerkSystem.Perk.SHIELD):
				var sh_b := _make_dark_key("USE [SH] SHIELD")
				sh_b.pressed.connect(func() -> void: perk_requested.emit(PerkSystem.Perk.SHIELD))
				_banner_actions.add_child(sh_b)
			if held.has(PerkSystem.Perk.PIVOT):
				for item in [
					{"t": "PIVOT ↑", "d": DiceState.DIR_NORTH},
					{"t": "PIVOT ↓", "d": DiceState.DIR_SOUTH},
					{"t": "PIVOT ←", "d": DiceState.DIR_WEST},
					{"t": "PIVOT →", "d": DiceState.DIR_EAST},
				]:
					var pv_b := _make_dark_key(item["t"])
					var d_vec: Vector2i = item["d"]
					pv_b.pressed.connect(func() -> void: pivot_dir_requested.emit(d_vec))
					_banner_actions.add_child(pv_b)
			var pass_b := _make_dark_key("LOCK SCORE")
			pass_b.pressed.connect(func() -> void: skip_reaction_requested.emit())
			_banner_actions.add_child(pass_b)

		MatchState.Phase.ROUND_OVER:
			var w_str := "RED FLEET" if match_state.last_round_winner == 0 else "BLUE FLEET"
			_banner_title.text = "ROUND %d WON BY %s" % [match_state.round_number, w_str]
			_banner_sub.text = "Series: RED %d — %d BLUE" % [match_state.round_wins[0], match_state.round_wins[1]]
			var nxt_b := _make_dark_key("NEXT ROUND [ENTER]")
			nxt_b.pressed.connect(func() -> void: next_round_requested.emit())
			_banner_actions.add_child(nxt_b)

		MatchState.Phase.MATCH_OVER:
			var mw_str := "RED FLEET" if match_state.match_winner == 0 else "BLUE FLEET"
			_banner_title.text = "Q.E.D. — MATCH VICTORY: %s" % mw_str
			_banner_sub.text = "Final Series: RED %d — %d BLUE" % [match_state.round_wins[0], match_state.round_wins[1]]
			var rst_b := _make_dark_key("NEW MATCH")
			rst_b.pressed.connect(func() -> void: restart_match_requested.emit())
			_banner_actions.add_child(rst_b)
