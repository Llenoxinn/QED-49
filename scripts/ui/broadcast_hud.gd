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

# 1080p type scale: overline labels, body, titles, big figures.
const T_OVER := 14
const T_BODY := 18
const T_TITLE := 24
const T_FIG := 44
const EDGE := 40
const COL_W := 380
const NUMERALS := ["I", "II", "III"]
const TEAM_NAMES := ["RED", "BLUE"]

var _arrow_tex: Texture2D
var _bust_tex: Texture2D
var _chulbal_tex: Texture2D
var _kan_idong_tex: Texture2D
var _font_disp: Font
var _font_mono: Font
var _font_body: FontVariation # Archivo Bold sets too tight at 18px; open it up for running text

# Top-centre turn module
var _unit_tag_lbl: Label
var _arrow_hbox: HBoxContainer
var _arrow_key := ""
var _roll_btn: Button
var _chulbal_rect: TextureRect
var _roll_sub_lbl: Label
var _step_num_lbl: Label
var _timer_lbl: Label
var _timer_bar: ProgressBar
var _timer_total := 1.0
var _timer_phase := -1

# Side-column team panels, indexed by player
var _team_panels: Array[PanelContainer] = []
var _name_lbls: Array[Label] = []
var _turn_lbls: Array[Label] = []
var _score_lbls: Array[Label] = []
var _score_segs: Array = [] # per team: Array[Panel]
var _round_pips: Array = [] # per team: Array[Panel]
var _perk_btns: Array = [] # per team: Array[Button]
var _shown_perks: Array = [[], []] # perk ids behind each team's slot buttons

# Phase card (left column) and controls (right column)
var _phase_over: Label
var _phase_title: Label
var _phase_body: Label
var _status_lbl: Label
var _phase_rule: ColorRect
var _phase_actions: VBoxContainer
var _actions_key := ""
var _die_btns: Array[Button] = []
var _undo_btn: Button
var _faces_btn: Button
var _bot_btn: Button


func _ready() -> void:
	_arrow_tex = load("res://assets/icons/arrow_right.svg")
	_bust_tex = load("res://assets/icons/contestant_bust.svg")
	_chulbal_tex = load("res://assets/icons/ko_chulbal.svg")
	_kan_idong_tex = load("res://assets/icons/ko_kan_idong.svg")
	_font_disp = UWPalette.font_display()
	_font_mono = UWPalette.font_mono()
	_font_body = FontVariation.new()
	_font_body.base_font = _font_disp
	_font_body.spacing_glyph = 1
	_font_body.spacing_space = 2
	_build_hud()


# --- small builders ---------------------------------------------------------

func _label(text: String, font: Font, px: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	if font != null:
		l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	return l


func _overline(text: String) -> Label:
	return _label(text, _font_mono, T_OVER, UWPalette.INK_TECHNICAL)


func _vbox(sep: int) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


func _hbox(sep: int) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


func _card() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UWPalette.make_box(UWPalette.PAPER_WHITE, UWPalette.INK_PRIMARY, 2, 0, 20, 16))
	return p


func _rule() -> ColorRect:
	var r := ColorRect.new()
	r.custom_minimum_size = Vector2(0, 1)
	r.color = Color(UWPalette.INK_TECHNICAL, 0.35)
	return r


func _team_col(p: int) -> Color:
	return UWPalette.FLEET_CRIMSON if p == 0 else UWPalette.FLEET_COBALT


## Returns true (and remembers key) when a node's look must be rebuilt; skips per-frame StyleBox churn.
func _needs_paint(node: Object, key: String) -> bool:
	if node.get_meta("paint", "") == key:
		return false
	node.set_meta("paint", key)
	return true


func _key(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE # play is keyboard-driven; every key shows its shortcut
	b.custom_minimum_size = Vector2(0, 40)
	b.add_theme_font_override("font", _font_mono)
	b.add_theme_font_size_override("font_size", T_BODY)
	_paint_key(b, UWPalette.PAPER_WHITE, UWPalette.INK_PRIMARY)
	return b


func _paint_key(b: Button, fill: Color, ink: Color) -> void:
	if not _needs_paint(b, fill.to_html() + ink.to_html()):
		return
	b.add_theme_stylebox_override("normal", UWPalette.make_box(fill, UWPalette.INK_PRIMARY, 2, 0, 12, 6))
	b.add_theme_stylebox_override("hover", UWPalette.make_box(fill.darkened(0.08), UWPalette.INK_PRIMARY, 2, 0, 12, 6))
	b.add_theme_stylebox_override("pressed", UWPalette.make_box(UWPalette.INK_PRIMARY, UWPalette.INK_PRIMARY, 2, 0, 12, 6))
	b.add_theme_stylebox_override(
		"disabled", UWPalette.make_box(UWPalette.PAPER_WHITE, Color(UWPalette.INK_TECHNICAL, 0.35), 2, 0, 12, 6)
	)
	for slot in ["font_color", "font_hover_color", "font_focus_color"]:
		b.add_theme_color_override(slot, ink)
	b.add_theme_color_override("font_pressed_color", UWPalette.PAPER_WHITE)
	b.add_theme_color_override("font_disabled_color", Color(UWPalette.INK_TECHNICAL, 0.6))


func _flat(node: Control, slot: String, fill: Color, border: Color, width: int) -> void:
	if _needs_paint(node, "%s%s%d" % [fill.to_html(), border.to_html(), width]):
		node.add_theme_stylebox_override(slot, UWPalette.make_box(fill, border, width, 0, 20, 16))


# --- layout -----------------------------------------------------------------

func _build_hud() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_build_turn_module(root)

	# Side columns live on the empty floor left and right of the board, so nothing covers play.
	var left := _column(root, true)
	left.add_child(_build_team_panel(0))
	_spacer(left)
	left.add_child(_build_phase_card())

	var right := _column(root, false)
	right.add_child(_build_team_panel(1))
	_spacer(right)
	right.add_child(_build_controls())


func _column(root: Control, is_left: bool) -> VBoxContainer:
	var col := _vbox(16)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_left:
		col.set_anchors_preset(Control.PRESET_LEFT_WIDE)
		col.offset_left = EDGE
		col.offset_right = EDGE + COL_W
	else:
		col.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
		col.offset_left = -EDGE - COL_W
		col.offset_right = -EDGE
	col.offset_top = EDGE
	col.offset_bottom = -EDGE
	root.add_child(col)
	return col


func _spacer(col: VBoxContainer) -> void:
	var s := Control.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(s)


func _build_turn_module(root: Control) -> void:
	var row := _hbox(24)
	row.set_anchors_preset(Control.PRESET_CENTER_TOP)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.offset_top = 28
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(row)

	# Contestant glyph + speech-bubble step ribbon (University War schematic)
	var contestant := DashedFrame.new(16, 10)
	contestant.fill_color = Color(UWPalette.PAPER_WHITE, 0.92)
	contestant.custom_minimum_size = Vector2(120, 0)
	row.add_child(contestant)
	var c_v := _vbox(4)
	c_v.alignment = BoxContainer.ALIGNMENT_END
	contestant.add_child(c_v)
	_unit_tag_lbl = _label("RED · I", _font_mono, T_OVER, UWPalette.FLEET_CRIMSON)
	_unit_tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c_v.add_child(_unit_tag_lbl)
	var bust := TextureRect.new()
	bust.texture = _bust_tex
	bust.custom_minimum_size = Vector2(60, 64)
	bust.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bust.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bust.modulate = UWPalette.INK_PRIMARY
	c_v.add_child(bust)

	var bubble_align := _vbox(0)
	bubble_align.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bubble_align)
	var speech := SpeechBubble.new()
	speech.custom_minimum_size = Vector2(230, 60)
	bubble_align.add_child(speech)
	_arrow_hbox = _hbox(8)
	_arrow_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	speech.add_child(_arrow_hbox)

	# 출발 / ROLL pedestal
	_roll_btn = Button.new()
	_roll_btn.custom_minimum_size = Vector2(124, 104)
	_roll_btn.focus_mode = Control.FOCUS_NONE
	_roll_btn.pressed.connect(func() -> void: roll_requested.emit())
	row.add_child(_roll_btn)
	var r_v := _vbox(6)
	r_v.set_anchors_preset(Control.PRESET_FULL_RECT)
	r_v.alignment = BoxContainer.ALIGNMENT_CENTER
	r_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_roll_btn.add_child(r_v)
	_chulbal_rect = TextureRect.new()
	_chulbal_rect.texture = _chulbal_tex
	_chulbal_rect.custom_minimum_size = Vector2(72, 30)
	_chulbal_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_chulbal_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_chulbal_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r_v.add_child(_chulbal_rect)
	_roll_sub_lbl = _label("0 / 3", _font_mono, T_OVER, UWPalette.INK_TECHNICAL)
	_roll_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r_v.add_child(_roll_sub_lbl)

	# [N] 칸 이동 + turn clock
	var step_box := DashedFrame.new(20, 12)
	step_box.fill_color = Color(UWPalette.PAPER_WHITE, 0.92)
	step_box.custom_minimum_size = Vector2(240, 0)
	row.add_child(step_box)
	var s_v := _vbox(8)
	s_v.alignment = BoxContainer.ALIGNMENT_CENTER
	step_box.add_child(s_v)
	var ko_row := _hbox(6)
	ko_row.alignment = BoxContainer.ALIGNMENT_CENTER
	s_v.add_child(ko_row)
	_step_num_lbl = _label("[3]", _font_mono, T_TITLE, UWPalette.INK_PRIMARY)
	ko_row.add_child(_step_num_lbl)
	var kan := TextureRect.new()
	kan.texture = _kan_idong_tex
	kan.custom_minimum_size = Vector2(92, 28)
	kan.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	kan.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	kan.modulate = UWPalette.INK_PRIMARY
	ko_row.add_child(kan)
	_timer_lbl = _label("25.0s", _font_mono, T_TITLE, UWPalette.INK_PRIMARY)
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s_v.add_child(_timer_lbl)
	_timer_bar = ProgressBar.new()
	_timer_bar.show_percentage = false
	_timer_bar.custom_minimum_size = Vector2(0, 8)
	_timer_bar.add_theme_stylebox_override(
		"background", UWPalette.make_box(Color(0, 0, 0, 0), Color(UWPalette.INK_TECHNICAL, 0.45), 1, 0, 0, 0)
	)
	_timer_bar.add_theme_stylebox_override("fill", UWPalette.make_box(UWPalette.INK_PRIMARY, UWPalette.INK_PRIMARY, 0, 0, 0, 0))
	s_v.add_child(_timer_bar)


func _build_team_panel(p: int) -> PanelContainer:
	var panel := _card()
	var v := _vbox(12)
	panel.add_child(v)

	var head := _hbox(8)
	v.add_child(head)
	var name_lbl := _label(TEAM_NAMES[p] + " FLEET", _font_disp, T_TITLE, _team_col(p))
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_lbl)
	# Filled tag: the active team reads by shape and text, not by border colour alone.
	var turn := _label("TO MOVE", _font_mono, T_OVER, UWPalette.PAPER_WHITE)
	turn.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	turn.add_theme_stylebox_override("normal", UWPalette.make_box(_team_col(p), _team_col(p), 0, 0, 8, 4))
	head.add_child(turn)

	var score_row := _hbox(10)
	v.add_child(score_row)
	var score := _label("+0", _font_mono, T_FIG, UWPalette.INK_PRIMARY)
	score_row.add_child(score)
	var target := _label("/ +%d TO WIN ROUND" % MatchState.TARGET_SCORE, _font_mono, T_OVER, UWPalette.INK_TECHNICAL)
	target.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	target.size_flags_vertical = Control.SIZE_FILL
	score_row.add_child(target)

	var seg_row := _hbox(6)
	v.add_child(seg_row)
	var segs: Array[Panel] = []
	for i in range(MatchState.TARGET_SCORE):
		var seg := Panel.new()
		seg.custom_minimum_size = Vector2(0, 12)
		seg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seg_row.add_child(seg)
		segs.append(seg)

	var rounds_row := _hbox(8)
	v.add_child(rounds_row)
	var r_lbl := _overline("ROUNDS (FIRST TO %d)" % MatchState.TARGET_ROUND_WINS)
	r_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rounds_row.add_child(r_lbl)
	var pips: Array[Panel] = []
	for i in range(MatchState.TARGET_ROUND_WINS):
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(18, 18)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rounds_row.add_child(pip)
		pips.append(pip)

	v.add_child(_rule())
	v.add_child(_overline("PERKS"))
	var perk_row := _hbox(8)
	v.add_child(perk_row)
	var pbs: Array[Button] = []
	for s in range(PerkSystem.MAX_SLOTS):
		var pb := _key("—")
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.disabled = true
		pb.pressed.connect(_on_perk_slot.bind(p, s))
		perk_row.add_child(pb)
		pbs.append(pb)

	_team_panels.append(panel)
	_name_lbls.append(name_lbl)
	_turn_lbls.append(turn)
	_score_lbls.append(score)
	_score_segs.append(segs)
	_round_pips.append(pips)
	_perk_btns.append(pbs)
	return panel


func _build_phase_card() -> PanelContainer:
	var card := _card()
	var v := _vbox(10)
	card.add_child(v)
	_phase_over = _overline("")
	v.add_child(_phase_over)
	_phase_title = _label("", _font_disp, T_TITLE, UWPalette.INK_PRIMARY)
	_phase_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_phase_title)
	_phase_body = _label("", _font_body, T_BODY, UWPalette.INK_PRIMARY)
	_phase_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_phase_body)
	_phase_rule = _rule()
	v.add_child(_phase_rule)
	_status_lbl = _label("", _font_body, T_BODY, UWPalette.INK_TECHNICAL)
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_status_lbl)
	_phase_actions = _vbox(8)
	v.add_child(_phase_actions)
	return card


func _build_controls() -> PanelContainer:
	var card := _card()
	var v := _vbox(10)
	card.add_child(v)

	v.add_child(_overline("CUBE · KEYS 1–3"))
	var fleet_row := _hbox(8)
	v.add_child(fleet_row)
	for i in range(MatchState.FLEET_SIZE):
		var fb := _key(NUMERALS[i])
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.pressed.connect(func() -> void: die_selected.emit(i))
		fleet_row.add_child(fb)
		_die_btns.append(fb)

	v.add_child(_overline("PATH · WASD / ARROWS"))
	_undo_btn = _key("UNDO STEP · BKSP")
	_undo_btn.pressed.connect(func() -> void: undo_requested.emit())
	v.add_child(_undo_btn)

	v.add_child(_rule())
	_faces_btn = _key("FACES: BLIND · TAB")
	_faces_btn.pressed.connect(func() -> void: toggle_practice_faces_requested.emit())
	v.add_child(_faces_btn)
	_bot_btn = _key("MODE: VS BOT")
	_bot_btn.pressed.connect(func() -> void: toggle_bot_mode_requested.emit())
	v.add_child(_bot_btn)
	return card


func _on_perk_slot(p: int, s: int) -> void:
	var held: Array = _shown_perks[p]
	if s < held.size():
		perk_requested.emit(held[s])


# --- refresh ----------------------------------------------------------------

func refresh_all(
	match_state: MatchState,
	practice_faces: bool,
	vs_bot: bool,
	time_left: float,
	status_msg: String,
	is_animating: bool
) -> void:
	var p := match_state.active_player
	var team_col := _team_col(p)
	var in_path := match_state.phase == MatchState.Phase.SELECT_AND_PATH

	_unit_tag_lbl.text = "%s · %s" % [TEAM_NAMES[p], NUMERALS[match_state.selected_die_idx]]
	_unit_tag_lbl.add_theme_color_override("font_color", team_col)
	_step_num_lbl.text = "[%d]" % match_state.required_steps
	_refresh_timer(match_state.phase, time_left)
	_rebuild_speech_arrows(match_state.queued_dirs, match_state.required_steps, team_col)

	var bot_turn := vs_bot and p == 1
	var ready_to_roll := (
		in_path and not is_animating and not bot_turn
		and match_state.queued_dirs.size() == match_state.required_steps
	)
	_roll_btn.disabled = not ready_to_roll
	if ready_to_roll:
		# Mint fill takes ink, not white: white on mint fails 4.5:1.
		_paint_key(_roll_btn, UWPalette.LEGAL_MINT, UWPalette.INK_PRIMARY)
		_roll_sub_lbl.text = "GO · ENTER"
	else:
		_paint_key(_roll_btn, UWPalette.PAPER_WHITE, UWPalette.INK_PRIMARY)
		_roll_btn.add_theme_stylebox_override("disabled", _roll_btn.get_theme_stylebox("normal"))
		_roll_sub_lbl.text = "%d / %d" % [match_state.queued_dirs.size(), match_state.required_steps]
	_chulbal_rect.modulate = UWPalette.INK_PRIMARY
	_roll_sub_lbl.add_theme_color_override("font_color", UWPalette.INK_PRIMARY if ready_to_roll else UWPalette.INK_TECHNICAL)

	for t in range(2):
		_refresh_team(t, match_state, vs_bot, is_animating)

	var human_turn := in_path and not is_animating and not bot_turn
	var movable := match_state.get_movable_dice_indices(p, match_state.required_steps)
	for i in range(MatchState.FLEET_SIZE):
		var btn := _die_btns[i]
		btn.disabled = not human_turn or not movable.has(i)
		if i == match_state.selected_die_idx and not btn.disabled:
			_paint_key(btn, team_col, UWPalette.PAPER_WHITE)
		else:
			_paint_key(btn, UWPalette.PAPER_WHITE, UWPalette.INK_PRIMARY)
	_undo_btn.disabled = not human_turn or match_state.queued_dirs.is_empty()

	_faces_btn.text = "FACES: SHOWN · TAB" if practice_faces else "FACES: BLIND · TAB"
	_bot_btn.text = "MODE: VS BOT" if vs_bot else "MODE: LOCAL 2P"

	_refresh_phase_card(match_state, vs_bot, status_msg, is_animating)


func _refresh_timer(phase: int, time_left: float) -> void:
	if phase != _timer_phase or time_left > _timer_total:
		_timer_phase = phase
		_timer_total = maxf(time_left, 0.01)
	var timed := phase == MatchState.Phase.MEMORIZE or phase == MatchState.Phase.SELECT_AND_PATH
	_timer_lbl.text = ("%.1fs" % maxf(0.0, time_left)) if timed else "—"
	_timer_bar.value = clampf(time_left / _timer_total, 0.0, 1.0) * 100.0 if timed else 0.0
	var low := timed and time_left <= 5.0
	_timer_lbl.add_theme_color_override("font_color", UWPalette.FLEET_CRIMSON if low else UWPalette.INK_PRIMARY)


func _refresh_team(t: int, ms: MatchState, vs_bot: bool, is_animating: bool) -> void:
	var col := _team_col(t)
	var over := ms.phase == MatchState.Phase.ROUND_OVER or ms.phase == MatchState.Phase.MATCH_OVER
	var active := t == ms.active_player and not over
	_flat(_team_panels[t], "panel", UWPalette.PAPER_WHITE, col if active else UWPalette.INK_PRIMARY, 4 if active else 2)
	_turn_lbls[t].modulate.a = 1.0 if active else 0.0
	_name_lbls[t].text = TEAM_NAMES[t] + (" · BOT" if vs_bot and t == 1 else " FLEET")

	var score: int = ms.scores[t]
	_score_lbls[t].text = ("%+d" % score).replace("-", "−")
	var segs: Array[Panel] = _score_segs[t]
	for i in range(segs.size()):
		var filled := i < score
		_flat(segs[i], "panel", col if filled else Color(0, 0, 0, 0), col if filled else Color(UWPalette.INK_TECHNICAL, 0.45), 1)
	var pips: Array[Panel] = _round_pips[t]
	for i in range(pips.size()):
		var won := i < ms.round_wins[t]
		_flat(pips[i], "panel", UWPalette.INK_PRIMARY if won else Color(0, 0, 0, 0), UWPalette.INK_PRIMARY, 2)

	var held: Array = ms.perks[t]
	_shown_perks[t] = held.duplicate()
	var can_act := t == ms.active_player and not is_animating and not (vs_bot and t == 1)
	var pbs: Array[Button] = _perk_btns[t]
	for s in range(pbs.size()):
		var pb := pbs[s]
		if s < held.size():
			var pk: int = held[s]
			pb.text = "%s %s" % [PerkSystem.code(pk), PerkSystem.display_name(pk)]
			pb.disabled = not (
				can_act
				and (
					(ms.phase == MatchState.Phase.SELECT_AND_PATH and PerkSystem.is_pre_move(pk))
					or (ms.phase == MatchState.Phase.REACTION_WINDOW and pk == PerkSystem.Perk.SHIELD)
				)
			)
		else:
			pb.text = "—"
			pb.disabled = true


func _rebuild_speech_arrows(queued: Array[Vector2i], req: int, arrow_col: Color) -> void:
	var key := "%s|%d|%s" % [str(queued), req, arrow_col.to_html()]
	if key == _arrow_key:
		return
	_arrow_key = key
	for child in _arrow_hbox.get_children():
		child.queue_free()

	for i in range(req):
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(30, 30)
		if i < queued.size():
			slot.add_theme_stylebox_override("panel", UWPalette.make_box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, 2, 2))
			var holder := Control.new()
			holder.custom_minimum_size = Vector2(24, 24)
			slot.add_child(holder)
			var tex_r := TextureRect.new()
			tex_r.texture = _arrow_tex
			tex_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tex_r.size = Vector2(22, 22)
			tex_r.position = Vector2(1, 1)
			tex_r.pivot_offset = Vector2(11, 11)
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
			slot.add_theme_stylebox_override(
				"panel", UWPalette.make_box(UWPalette.PAPER_WHITE.darkened(0.04), Color(UWPalette.INK_TECHNICAL, 0.4), 1, 2, 2, 2)
			)
			var num := _label(str(i + 1), _font_mono, T_OVER, UWPalette.INK_TECHNICAL)
			num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			slot.add_child(num)
		_arrow_hbox.add_child(slot)


func _refresh_phase_card(ms: MatchState, vs_bot: bool, status_msg: String, is_animating: bool) -> void:
	var p := ms.active_player
	var held: Array = ms.perks[p]
	var bot_turn := vs_bot and p == 1 # the bot resolves its own challenge/reaction in arena_match
	var actions: Array = [] # each: [label, Callable, is_primary]

	match ms.phase:
		MatchState.Phase.MEMORIZE:
			var cfg := ms.get_round_config()
			_phase_over.text = "ROUND %d · %s" % [ms.round_number, str(cfg["name"]).to_upper()]
			_phase_title.text = "Memorize your fleet"
			_phase_body.text = "Study every cube face now. They go blind once you lock in."
			actions.append(["LOCK IN · SPACE", func() -> void: lock_in_memorize_requested.emit(), true])
		MatchState.Phase.SELECT_AND_PATH:
			var who: String = "Bot" if vs_bot and p == 1 else TEAM_NAMES[p].capitalize()
			_phase_over.text = "ROUND %d · TURN" % ms.round_number
			_phase_title.text = "%s to move" % who
			# The match loop's live hint ("Queue 4 steps…", last result) is the most specific copy here.
			_phase_body.text = status_msg if status_msg != "" else "Queue exactly %d steps, then press 출발." % ms.required_steps
		MatchState.Phase.CHALLENGE_LOCKDOWN:
			_phase_over.text = "CHALLENGE CELL"
			_phase_title.text = "Challenge lockdown"
			_phase_body.text = "The 15 s math keypad isn't built yet. Until it is, pick the outcome:"
			if not bot_turn:
				actions.append(["SOLVE · +1 PERK", func() -> void: challenge_test_resolved.emit(true), true])
				actions.append(["MISS · OPPONENT STEALS", func() -> void: challenge_test_resolved.emit(false), false])
		MatchState.Phase.REACTION_WINDOW:
			_phase_over.text = "LANDING"
			_phase_title.text = "Reaction window"
			_phase_body.text = "Shield the result, or tip the cube 90° with Pivot, before the score locks."
			if not bot_turn:
				if held.has(PerkSystem.Perk.SHIELD):
					actions.append(["USE SHIELD", func() -> void: perk_requested.emit(PerkSystem.Perk.SHIELD), false])
				if held.has(PerkSystem.Perk.PIVOT):
					for item in [["PIVOT ↑", DiceState.DIR_NORTH], ["PIVOT ↓", DiceState.DIR_SOUTH],
							["PIVOT ←", DiceState.DIR_WEST], ["PIVOT →", DiceState.DIR_EAST]]:
						var d_vec: Vector2i = item[1]
						actions.append([item[0], func() -> void: pivot_dir_requested.emit(d_vec), false])
				actions.append(["LOCK SCORE", func() -> void: skip_reaction_requested.emit(), true])
		MatchState.Phase.ROUND_OVER:
			_phase_over.text = "ROUND %d" % ms.round_number
			_phase_title.text = "%s wins the round" % TEAM_NAMES[ms.last_round_winner].capitalize()
			_phase_body.text = "Series: Red %d – %d Blue" % [ms.round_wins[0], ms.round_wins[1]]
			actions.append(["NEXT ROUND · ENTER", func() -> void: next_round_requested.emit(), true])
		MatchState.Phase.MATCH_OVER:
			_phase_over.text = "Q.E.D."
			_phase_title.text = "%s wins the match" % TEAM_NAMES[ms.match_winner].capitalize()
			_phase_body.text = "Final series: Red %d – %d Blue" % [ms.round_wins[0], ms.round_wins[1]]
			actions.append(["NEW MATCH", func() -> void: restart_match_requested.emit(), true])

	# Memorize and path phases already say what status_msg says; elsewhere it carries the last result.
	_status_lbl.text = status_msg
	_status_lbl.visible = status_msg != "" and ms.phase != MatchState.Phase.MEMORIZE and ms.phase != MatchState.Phase.SELECT_AND_PATH

	_phase_rule.visible = _status_lbl.visible or (not actions.is_empty() and not is_animating)

	var key := "%d|%s|%s|%s" % [ms.phase, str(held), str(is_animating), str(bot_turn)]
	if key == _actions_key:
		return
	_actions_key = key
	for c in _phase_actions.get_children():
		c.queue_free()
	if is_animating:
		return
	for a in actions:
		var b := _key(a[0])
		if a[2]:
			_paint_key(b, UWPalette.LEGAL_MINT, UWPalette.INK_PRIMARY)
		b.pressed.connect(a[1])
		_phase_actions.add_child(b)
