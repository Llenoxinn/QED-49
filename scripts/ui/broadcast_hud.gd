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
signal language_requested()
signal toggle_reduced_motion_requested()
signal toggle_sound_requested()
signal timer_urgent_tick()
signal roll_ready_stamped()
signal tally_drawn()
signal net_fold_toggled()
signal keypad_pressed()

# The HUD is an exam answer sheet (DESIGN.md §4.2): printed 명조 type for the paper itself,
# handwriting for what the players and the grader write on it.
# 1080p type scale: 18 body/keys, 26 titles, 34 handwritten names, 52 handwritten score.
const T_BODY := 18
const T_TITLE := 26
const T_NAME := 34
const T_FIG := 52
const EDGE := 40
const COL_W := 380
const NUMERALS := ["I", "II", "III"]
const TEAM_NAMES := ["Red", "Blue"] # translation keys; shown through tr()
const LANGUAGE_NAMES := {"en": "English", "ko": "한국어", "ja": "日本語"} # endonyms, never translated


## Tally: four pen strokes and a fifth across, over faint pencil guides for the five to win.
class Tally extends Control:
	var count := -1
	var ink := Color.BLACK
	var stroke_progress := 1.0
	var animated_stroke_idx := -1
	var _tw: Tween

	func _init() -> void:
		custom_minimum_size = Vector2(110, 48)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_state(n: int, c: Color, reduce: bool = false) -> void:
		if n == count and c == ink:
			return
		var prev := count
		count = n
		ink = c
		if prev >= 0 and n > prev and n >= 1 and n <= 5 and not reduce and is_inside_tree():
			if _tw != null and _tw.is_valid():
				_tw.kill()
			animated_stroke_idx = n - 1
			stroke_progress = 0.0
			_tw = create_tween()
			_tw.tween_method(
				func(v: float) -> void:
					stroke_progress = v
					queue_redraw(),
				0.0,
				1.0,
				0.15
			).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_tw.tween_callback(func() -> void:
				animated_stroke_idx = -1
				stroke_progress = 1.0
				queue_redraw()
			)
		else:
			animated_stroke_idx = -1
			stroke_progress = 1.0
		queue_redraw()

	func _draw() -> void:
		var top := 6.0
		var h := size.y - 12.0
		var gap := 17.0
		var guide := Color(UWPalette.INK_TECHNICAL, 0.28)
		var leans: Array[float] = [1.5, -1.0, 2.0, -0.5] # fixed lean per stroke: written, not stamped
		for i in range(4):
			var x := 10.0 + i * gap
			var p0 := Vector2(x + leans[i], top)
			var p1 := Vector2(x - leans[i] * 0.5, top + h)
			if i < count:
				if i == animated_stroke_idx and stroke_progress < 0.999:
					draw_line(p0, p1, guide, 1.5, true)
					if stroke_progress > 0.01:
						draw_line(p0, p0.lerp(p1, stroke_progress), ink, 3.0, true)
				else:
					draw_line(p0, p1, ink, 3.0, true)
			else:
				draw_line(p0, p1, guide, 1.5, true)
		var c0 := Vector2(2.0, top + h * 0.8)
		var c1 := Vector2(10.0 + 3.0 * gap + 8.0, top + h * 0.2)
		if count >= 5:
			if animated_stroke_idx == 4 and stroke_progress < 0.999:
				draw_line(c0, c1, guide, 1.5, true)
				if stroke_progress > 0.01:
					draw_line(c0, c0.lerp(c1, stroke_progress), ink, 3.0, true)
			else:
				draw_line(c0, c1, ink, 3.0, true)
		else:
			draw_line(c0, c1, guide, 1.5, true)


## A printed answer box, ticked in pen when the round is won.
class TickBox extends Control:
	var checked := false
	var ink := Color.BLACK
	var tick_progress := 1.0
	var _tw: Tween

	func _init() -> void:
		custom_minimum_size = Vector2(28, 28)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_state(on: bool, c: Color, reduce: bool = false) -> void:
		if on == checked and c == ink:
			return
		var turned_on := on and not checked
		checked = on
		ink = c
		if turned_on and not reduce and is_inside_tree():
			if _tw != null and _tw.is_valid():
				_tw.kill()
			tick_progress = 0.0
			_tw = create_tween()
			_tw.tween_method(
				func(v: float) -> void:
					tick_progress = v
					queue_redraw(),
				0.0,
				1.0,
				0.18
			).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			tick_progress = 1.0
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(3, 5, 20, 20), UWPalette.INK_PRIMARY, false, 1.5)
		if checked and tick_progress > 0.01:
			var a := Vector2(6, 15)
			var b := Vector2(12, 22)
			var c := Vector2(26, 1)
			if tick_progress >= 0.999:
				draw_polyline(PackedVector2Array([a, b, c]), ink, 3.5, true)
			elif tick_progress <= 0.30:
				draw_line(a, a.lerp(b, tick_progress / 0.30), ink, 3.5, true)
			else:
				draw_polyline(PackedVector2Array([a, b, b.lerp(c, (tick_progress - 0.30) / 0.70)]), ink, 3.5, true)


## Hand-drawn grader verdict mark: ○ (+1), — (0), × (-1).
class GradeMark extends Control:
	var delta := 0
	var ink := Color.BLACK

	func _init() -> void:
		custom_minimum_size = Vector2(46, 46)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_verdict(d: int, c: Color) -> void:
		delta = d
		ink = c
		queue_redraw()

	func _draw() -> void:
		var mid := size * 0.5
		if delta > 0:
			draw_arc(mid, 16.0, 0.0, TAU, 36, ink, 4.0, true)
		elif delta < 0:
			draw_line(mid + Vector2(-13, -13), mid + Vector2(13, 13), ink, 4.0, true)
			draw_line(mid + Vector2(13, -13), mid + Vector2(-13, 13), ink, 4.0, true)
		else:
			draw_line(mid + Vector2(-15, 0), mid + Vector2(15, 0), ink, 4.0, true)


## Paper cut-in strip: crisp exam-paper banner with 4px rules and diagonal corner strokes.
class CutInStrip extends Control:
	var accent: Color = UWPalette.INK_PRIMARY

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), UWPalette.PAPER_WHITE, true)
		draw_rect(Rect2(0, 0, size.x, 4), accent, true)
		draw_rect(Rect2(0, size.y - 4, size.x, 4), accent, true)
		draw_line(Vector2(0, 4), Vector2(0, size.y - 4), UWPalette.INK_PRIMARY, 1.5, true)
		draw_line(Vector2(size.x, 4), Vector2(size.x, size.y - 4), UWPalette.INK_PRIMARY, 1.5, true)
		for i in range(3):
			var ox := 14.0 + float(i) * 10.0
			draw_line(Vector2(ox, 10), Vector2(ox - 8.0, size.y - 10), Color(UWPalette.INK_TECHNICAL, 0.25), 1.5, true)
			draw_line(Vector2(size.x - ox, 10), Vector2(size.x - ox + 8.0, size.y - 10), Color(UWPalette.INK_TECHNICAL, 0.25), 1.5, true)


## Exam answer-choice mark: a printed digit in a circle (the bundled fonts have no ①②③).
class ChoiceMark extends Control:
	var digit := 1
	var font: Font
	var ink := Color.BLACK

	func _init(n: int, f: Font, c: Color) -> void:
		digit = n
		font = f
		ink = c
		custom_minimum_size = Vector2(26, 26)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var mid := size * 0.5
		draw_arc(mid, 11.0, 0.0, TAU, 40, ink, 1.5, true)
		var s := str(digit)
		var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_string(font, Vector2(mid.x - w * 0.5, mid.y + 5.5), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink)


var _arrow_tex: Texture2D
var _bust_tex: Texture2D
var _chulbal_tex: Texture2D
var _kan_idong_tex: Texture2D
var _rps_textures: Dictionary = {}
var _font_print: Font
var _font_bold: Font
var _font_hand: Font

# Top-centre turn module
var reduced_motion: bool = false
var _unit_tag_lbl: Label
var _arrow_hbox: HBoxContainer
var _arrow_key := ""
var _arrow_slots: Array[Control] = []
var _prev_arrow_count: int = 0
var _consumed_steps: int = 0
var _roll_btn: Button
var _prev_ready_to_roll: bool = false
var _chulbal_rect: TextureRect
var _roll_sub_lbl: Label
var _step_num_lbl: Label
var _last_turn_sig := ""
var _last_req_steps: int = -1
var _step_flip_tw: Tween
var _step_flip_active: bool = false
var _timer_lbl: Label
var _timer_bar: ProgressBar
var _timer_total := 1.0
var _timer_phase := -1
var _last_urgent_sec: int = -1
var _prev_round_num: int = 1

# Side-column answer sheets, indexed by player
var _team_panels: Array[PanelContainer] = []
var _name_lbls: Array[Label] = []
var _turn_lbls: Array[Label] = []
var _prev_turn_active: Array[bool] = [false, false]
var _score_lbls: Array[Label] = []
var _tallies: Array[Tally] = []
var _target_lbls: Array[Label] = []
var _first_to_lbls: Array[Label] = []
var _round_boxes: Array = [] # per team: Array[TickBox]
var _perk_btns: Array = [] # per team: Array[Button]
var _shown_perks: Array = [[], []] # perk ids behind each team's slot buttons
var _prev_scores: Array[int] = [-999, -999]

# Grader outcome stamp overlay
var _outcome_stamp: PanelContainer
var _outcome_mark: GradeMark
var _outcome_cube_icon: TextureRect
var _outcome_slab_icon: TextureRect
var _outcome_lbl: Label
var _outcome_tw: Tween

# Paper cut-in banner overlay
var _cutin_host: Control
var _cutin_strip: CutInStrip
var _cutin_title: Label
var _cutin_sub: Label
var _cutin_tw: Tween

# Question card (left column) and controls (right column)
var _memorize_lab: MemorizeLab3D
var _lab_key := ""
var _lab_round := -1
var _challenge_keypad: ChallengeKeypad
var _keypad_open: bool = false
var _question_card: PanelContainer
var _question_body: VBoxContainer
var _prev_card_phase: int = -1
var _phase_over: Label
var _op_hint_lbl: Label
var _phase_title: Label
var _phase_body: Label
var _phase_rule: ColorRect
var _status_lbl: Label
var _phase_actions: VBoxContainer
var _actions_key := ""
var _die_btns: Array[Button] = []
var _undo_btn: Button
var _faces_btn: Button
var _bot_btn: Button
var _lang_btn: Button
var _motion_btn: Button
var _sound_btn: Button


func _ready() -> void:
	_arrow_tex = load("res://assets/icons/arrow_right.svg")
	_bust_tex = load("res://assets/icons/contestant_bust.svg")
	_chulbal_tex = load("res://assets/icons/ko_chulbal.svg")
	_kan_idong_tex = load("res://assets/icons/ko_kan_idong.svg")
	_rps_textures = {
		DiceState.Symbol.ROCK: load("res://assets/icons/rps_rock.svg"),
		DiceState.Symbol.PAPER: load("res://assets/icons/rps_paper.svg"),
		DiceState.Symbol.SCISSORS: load("res://assets/icons/rps_scissors.svg"),
	}
	_font_print = UWPalette.font_print()
	_font_bold = UWPalette.font_print_bold()
	_font_hand = UWPalette.font_hand()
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


## Printed form label ("Score", "Rounds"): sentence case, light graphite, never an eyebrow.
func _field(text: String) -> Label:
	var l := _label(text, _font_print, T_BODY, UWPalette.INK_TECHNICAL)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(76, 0)
	return l


func _vbox(sep: int) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


func _hbox(sep: int) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


## Answer-sheet box: thick printed rule on top, hairline on the other sides.
func _sheet_box(rule: Color, top: int) -> StyleBoxFlat:
	var sb := UWPalette.make_box(UWPalette.PAPER_WHITE, rule, 1, 0, 20, 16)
	sb.border_width_top = top
	return sb


func _card() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _sheet_box(UWPalette.INK_PRIMARY, 4))
	return p


func _rule() -> ColorRect:
	var r := ColorRect.new()
	r.custom_minimum_size = Vector2(0, 1)
	r.color = Color(UWPalette.INK_TECHNICAL, 0.45)
	return r


func _team_col(p: int) -> Color:
	return UWPalette.team_ink(p)


## Returns true (and remembers key) when a node's look must be rebuilt; skips per-frame StyleBox churn.
func _needs_paint(node: Object, key: String) -> bool:
	if node.get_meta("paint", "") == key:
		return false
	node.set_meta("paint", key)
	return true


func _key(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE # play is keyboard-driven; every key prints its shortcut
	b.custom_minimum_size = Vector2(0, 42)
	b.add_theme_font_override("font", _font_print)
	b.add_theme_font_size_override("font_size", T_BODY)
	_paint_key(b, UWPalette.PAPER_WHITE, UWPalette.INK_PRIMARY)
	_bind_press_feedback(b)
	return b


func _bind_press_feedback(b: Button) -> void:
	b.button_down.connect(func() -> void:
		if reduced_motion or b.disabled or not b.is_inside_tree():
			return
		if b.has_meta("press_tw"):
			var prev: Tween = b.get_meta("press_tw")
			if prev != null and prev.is_valid():
				prev.kill()
		b.pivot_offset = b.size * 0.5
		var tw := b.create_tween()
		b.set_meta("press_tw", tw)
		tw.tween_property(b, "scale", Vector2(0.97, 0.97), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	b.button_up.connect(func() -> void:
		if not b.is_inside_tree():
			return
		if b.has_meta("press_tw"):
			var prev: Tween = b.get_meta("press_tw")
			if prev != null and prev.is_valid():
				prev.kill()
		if b.scale != Vector2.ONE:
			b.pivot_offset = b.size * 0.5
			var tw := b.create_tween()
			b.set_meta("press_tw", tw)
			tw.tween_property(b, "scale", Vector2.ONE, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)


## Printed answer box; `fill` is the paper (or the ink when the key is selected / stamped).
func _paint_key(b: Button, fill: Color, ink: Color) -> void:
	if not _needs_paint(b, fill.to_html() + ink.to_html()):
		return
	b.add_theme_stylebox_override("normal", UWPalette.make_box(fill, UWPalette.INK_PRIMARY, 1, 2, 12, 6))
	b.add_theme_stylebox_override("hover", UWPalette.make_box(fill.darkened(0.07), UWPalette.INK_PRIMARY, 2, 2, 12, 6))
	b.add_theme_stylebox_override("pressed", UWPalette.make_box(UWPalette.INK_PRIMARY, UWPalette.INK_PRIMARY, 1, 2, 12, 6))
	b.add_theme_stylebox_override(
		"disabled", UWPalette.make_box(UWPalette.PAPER_WHITE, Color(UWPalette.INK_TECHNICAL, 0.35), 1, 2, 12, 6)
	)
	for slot in ["font_color", "font_hover_color", "font_focus_color"]:
		b.add_theme_color_override(slot, ink)
	b.add_theme_color_override("font_pressed_color", UWPalette.PAPER_WHITE)
	b.add_theme_color_override("font_disabled_color", Color(UWPalette.INK_TECHNICAL, 0.6))


# --- layout -----------------------------------------------------------------

func _build_hud() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_build_turn_module(root)

	# Side columns live on the desk left and right of the board, so nothing covers play.
	var left := _column(root, true)
	left.add_child(_build_team_panel(0))
	_memorize_lab = MemorizeLab3D.new()
	_memorize_lab.visible = false
	_memorize_lab.fold_toggled.connect(func() -> void: net_fold_toggled.emit())
	left.add_child(_memorize_lab)
	_challenge_keypad = ChallengeKeypad.new()
	_challenge_keypad.visible = false
	_challenge_keypad.submitted.connect(func(ok: bool) -> void: challenge_test_resolved.emit(ok))
	_challenge_keypad.key_pressed.connect(func() -> void: keypad_pressed.emit())
	_challenge_keypad.urgent_tick.connect(func() -> void: timer_urgent_tick.emit())
	left.add_child(_challenge_keypad)
	_spacer(left)
	_question_card = _build_question_card()
	left.add_child(_question_card)

	var right := _column(root, false)
	right.add_child(_build_team_panel(1))
	_spacer(right)
	right.add_child(_build_controls())

	_build_outcome_stamp(root)
	_build_cutin_banner(root)


func _build_cutin_banner(root: Control) -> void:
	_cutin_host = Control.new()
	_cutin_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutin_host.anchor_left = 0.5
	_cutin_host.anchor_right = 0.5
	_cutin_host.anchor_top = 0.44
	_cutin_host.anchor_bottom = 0.44
	_cutin_host.offset_left = -410
	_cutin_host.offset_right = 410
	_cutin_host.offset_top = -52
	_cutin_host.offset_bottom = 52
	_cutin_host.visible = false
	root.add_child(_cutin_host)

	_cutin_strip = CutInStrip.new()
	_cutin_strip.size = Vector2(820, 104)
	_cutin_host.add_child(_cutin_strip)

	var v := _vbox(4)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutin_strip.add_child(v)

	_cutin_title = _label("", _font_bold, 32, UWPalette.INK_PRIMARY)
	_cutin_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cutin_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_cutin_title)

	_cutin_sub = _label("", _font_hand, 24, UWPalette.INK_TECHNICAL)
	_cutin_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cutin_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_cutin_sub)


func _build_outcome_stamp(root: Control) -> void:
	_outcome_stamp = PanelContainer.new()
	_outcome_stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_outcome_stamp.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_outcome_stamp.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_outcome_stamp.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_outcome_stamp.offset_bottom = -18
	_outcome_stamp.visible = false
	_outcome_stamp.add_theme_stylebox_override("panel", UWPalette.make_box(UWPalette.PAPER_WHITE, UWPalette.INK_PRIMARY, 2, 0, 22, 12))
	root.add_child(_outcome_stamp)

	var h := _hbox(14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	_outcome_stamp.add_child(h)

	_outcome_mark = GradeMark.new()
	h.add_child(_outcome_mark)

	_outcome_cube_icon = TextureRect.new()
	_outcome_cube_icon.custom_minimum_size = Vector2(30, 30)
	_outcome_cube_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_outcome_cube_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_outcome_cube_icon.modulate = UWPalette.INK_PRIMARY
	_outcome_cube_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(_outcome_cube_icon)

	var sep := _label("/", _font_print, T_TITLE, UWPalette.INK_TECHNICAL)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(sep)

	_outcome_slab_icon = TextureRect.new()
	_outcome_slab_icon.custom_minimum_size = Vector2(30, 30)
	_outcome_slab_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_outcome_slab_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_outcome_slab_icon.modulate = UWPalette.SLAB_TOP
	_outcome_slab_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(_outcome_slab_icon)

	_outcome_lbl = _label("", _font_hand, 30, UWPalette.INK_PRIMARY)
	_outcome_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(_outcome_lbl)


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

	# Contestant glyph + speech-bubble step ribbon (University War schematic, drawn in graphite)
	var contestant := DashedFrame.new(16, 10)
	contestant.fill_color = UWPalette.PAPER_WHITE
	contestant.stroke_color = UWPalette.INK_PRIMARY
	contestant.custom_minimum_size = Vector2(124, 0)
	row.add_child(contestant)
	var c_v := _vbox(2)
	c_v.alignment = BoxContainer.ALIGNMENT_END
	contestant.add_child(c_v)
	_unit_tag_lbl = _label("Red I", _font_hand, 24, UWPalette.FLEET_CRIMSON)
	_unit_tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c_v.add_child(_unit_tag_lbl)
	var bust := TextureRect.new()
	bust.texture = _bust_tex
	bust.custom_minimum_size = Vector2(60, 60)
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

	# 출발 / ROLL: a printed box that becomes an inked stamp once the path is complete
	_roll_btn = Button.new()
	_roll_btn.custom_minimum_size = Vector2(124, 104)
	_roll_btn.focus_mode = Control.FOCUS_NONE
	_roll_btn.pressed.connect(func() -> void: roll_requested.emit())
	_bind_press_feedback(_roll_btn)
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
	_roll_sub_lbl = _label("0 / 3", _font_print, T_BODY, UWPalette.INK_TECHNICAL)
	_roll_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r_v.add_child(_roll_sub_lbl)

	# [N] 칸 이동 + exam clock
	var step_box := DashedFrame.new(20, 12)
	step_box.fill_color = UWPalette.PAPER_WHITE
	step_box.stroke_color = UWPalette.INK_PRIMARY
	step_box.custom_minimum_size = Vector2(240, 0)
	row.add_child(step_box)
	var s_v := _vbox(8)
	s_v.alignment = BoxContainer.ALIGNMENT_CENTER
	step_box.add_child(s_v)
	var ko_row := _hbox(6)
	ko_row.alignment = BoxContainer.ALIGNMENT_CENTER
	s_v.add_child(ko_row)
	_step_num_lbl = _label("[3]", _font_bold, T_TITLE, UWPalette.INK_PRIMARY)
	ko_row.add_child(_step_num_lbl)
	var kan := TextureRect.new()
	kan.texture = _kan_idong_tex
	kan.custom_minimum_size = Vector2(92, 28)
	kan.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	kan.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	kan.modulate = UWPalette.INK_PRIMARY
	ko_row.add_child(kan)
	_timer_lbl = _label("25.0s", _font_bold, T_TITLE, UWPalette.INK_PRIMARY)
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

	var head := _hbox(10)
	v.add_child(head)
	head.add_child(_field("Name"))
	var name_lbl := _label(TEAM_NAMES[p], _font_hand, T_NAME, _team_col(p))
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(name_lbl)
	# Rubber stamp: the active team reads by a stamped word, not by colour alone.
	var turn := _label("To move", _font_hand, 22, _team_col(p))
	turn.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	turn.modulate.a = 0.0
	turn.add_theme_stylebox_override("normal", UWPalette.make_box(Color(0, 0, 0, 0), _team_col(p), 2, 16, 12, 2))
	head.add_child(turn)

	var score_row := _hbox(12)
	v.add_child(score_row)
	score_row.add_child(_field("Score"))
	var score := _label("+0", _font_hand, T_FIG, _team_col(p))
	score.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	score.custom_minimum_size = Vector2(70, 0)
	score_row.add_child(score)
	var tally := Tally.new()
	tally.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	score_row.add_child(tally)
	var target := _label("", _font_print, T_BODY, UWPalette.INK_TECHNICAL)
	target.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	score_row.add_child(target)

	var rounds_row := _hbox(8)
	v.add_child(rounds_row)
	rounds_row.add_child(_field("Rounds"))
	var boxes: Array[TickBox] = []
	for i in range(MatchState.TARGET_ROUND_WINS):
		var box := TickBox.new()
		box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rounds_row.add_child(box)
		boxes.append(box)
	var r_hint := _label("", _font_print, T_BODY, UWPalette.INK_TECHNICAL)
	r_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rounds_row.add_child(r_hint)

	v.add_child(_rule())
	var perk_row := _hbox(8)
	v.add_child(perk_row)
	perk_row.add_child(_field("Perks"))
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
	_tallies.append(tally)
	_target_lbls.append(target)
	_first_to_lbls.append(r_hint)
	_round_boxes.append(boxes)
	_perk_btns.append(pbs)
	return panel


func _build_question_card() -> PanelContainer:
	var card := _card()
	var v := _vbox(10)
	_question_body = v
	card.add_child(v)
	_phase_over = _label("", _font_print, T_BODY, UWPalette.INK_TECHNICAL)
	v.add_child(_phase_over)
	_op_hint_lbl = _label("", _font_bold, T_BODY, UWPalette.INK_PRIMARY)
	_op_hint_lbl.visible = false
	v.add_child(_op_hint_lbl)
	_phase_title = _label("", _font_bold, T_TITLE, UWPalette.INK_PRIMARY)
	_phase_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_phase_title)
	_phase_body = _label("", _font_print, T_BODY, UWPalette.INK_PRIMARY)
	_phase_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_phase_body.add_theme_constant_override("line_spacing", 4)
	v.add_child(_phase_body)
	_phase_rule = _rule()
	v.add_child(_phase_rule)
	# The grader's margin note: the last result, in handwriting.
	_status_lbl = _label("", _font_hand, 24, UWPalette.INK_PRIMARY)
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_status_lbl)
	_phase_actions = _vbox(8)
	v.add_child(_phase_actions)
	return card


func _build_controls() -> PanelContainer:
	var card := _card()
	var v := _vbox(12)
	card.add_child(v)

	var fleet_row := _hbox(8)
	v.add_child(fleet_row)
	fleet_row.add_child(_field("Cube"))
	for i in range(MatchState.FLEET_SIZE):
		var fb := _key("%s (%d)" % [NUMERALS[i], i + 1])
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.pressed.connect(func() -> void: die_selected.emit(i))
		fleet_row.add_child(fb)
		_die_btns.append(fb)

	var path_row := _hbox(8)
	v.add_child(path_row)
	path_row.add_child(_field("Path"))
	_undo_btn = _key("Undo step (Backspace)")
	_undo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_undo_btn.pressed.connect(func() -> void: undo_requested.emit())
	path_row.add_child(_undo_btn)
	var path_hint := _label("Steps: W A S D or arrow keys", _font_print, T_BODY, UWPalette.INK_TECHNICAL)
	v.add_child(path_hint)

	v.add_child(_rule())
	_faces_btn = _key("Faces: hidden (Tab)")
	_faces_btn.pressed.connect(func() -> void: toggle_practice_faces_requested.emit())
	v.add_child(_faces_btn)
	_bot_btn = _key("Opponent: bot")
	_bot_btn.pressed.connect(func() -> void: toggle_bot_mode_requested.emit())
	v.add_child(_bot_btn)
	_lang_btn = _key("")
	_lang_btn.pressed.connect(func() -> void: language_requested.emit())
	v.add_child(_lang_btn)
	_motion_btn = _key("")
	_motion_btn.pressed.connect(func() -> void: toggle_reduced_motion_requested.emit())
	v.add_child(_motion_btn)
	_sound_btn = _key("")
	_sound_btn.pressed.connect(func() -> void: toggle_sound_requested.emit())
	v.add_child(_sound_btn)
	return card


func _on_perk_slot(p: int, s: int) -> void:
	var held: Array = _shown_perks[p]
	if s < held.size():
		perk_requested.emit(held[s])


# --- refresh ----------------------------------------------------------------

func set_reduced_motion(val: bool) -> void:
	reduced_motion = val
	if _memorize_lab != null:
		_memorize_lab.set_reduced_motion(val)
	if _challenge_keypad != null:
		_challenge_keypad.reduced_motion = val


func toggle_net_fold() -> bool:
	if _memorize_lab != null and _memorize_lab.visible:
		_memorize_lab.toggle_fold()
		return true
	return false


func mark_step_consumed(step_index: int) -> void:
	_consumed_steps = maxi(_consumed_steps, step_index + 1)
	if step_index < 0 or step_index >= _arrow_slots.size():
		return
	var slot := _arrow_slots[step_index]
	if slot == null or not is_instance_valid(slot):
		return
	slot.pivot_offset = slot.size * 0.5
	if reduced_motion:
		slot.modulate.a = 0.30
		return
	var tw := slot.create_tween()
	tw.tween_property(slot, "scale", Vector2(1.2, 1.2), 0.04).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(slot, "modulate:a", 0.30, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(slot, "scale", Vector2(0.9, 0.9), 0.065).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func refresh_all(
	match_state: MatchState,
	practice_faces: bool,
	vs_bot: bool,
	time_left: float,
	status_msg: String,
	is_animating: bool,
	sound_enabled: bool = true
) -> void:
	if match_state.phase == MatchState.Phase.MEMORIZE and (match_state.round_number < _prev_round_num or _prev_card_phase == MatchState.Phase.MATCH_OVER):
		_prev_scores = [-999, -999]
		_prev_turn_active = [false, false]
		_last_turn_sig = ""
		_last_req_steps = -1
		_prev_card_phase = -1
	_prev_round_num = match_state.round_number

	var p := match_state.active_player
	var team_col := _team_col(p)
	var in_path := match_state.phase == MatchState.Phase.SELECT_AND_PATH

	_unit_tag_lbl.text = "%s %s" % [tr(TEAM_NAMES[p]), NUMERALS[match_state.selected_die_idx]]
	_unit_tag_lbl.add_theme_color_override("font_color", team_col)
	if in_path:
		var turn_sig := "%d|%d|%d" % [match_state.round_number, match_state.ply_count, p]
		if turn_sig != _last_turn_sig:
			_last_turn_sig = turn_sig
			_last_req_steps = match_state.required_steps
			_play_step_slot_flip(match_state.required_steps)
		elif match_state.required_steps != _last_req_steps:
			_last_req_steps = match_state.required_steps
			if _step_flip_tw != null and _step_flip_tw.is_valid():
				_step_flip_tw.kill()
			_step_flip_active = false
			_step_num_lbl.text = "[%d]" % match_state.required_steps
			if not reduced_motion:
				_punch_control(_step_num_lbl, 1.22, 0.14)
		elif not _step_flip_active:
			_step_num_lbl.text = "[%d]" % match_state.required_steps
	else:
		if _step_flip_tw != null and _step_flip_tw.is_valid():
			_step_flip_tw.kill()
		_step_flip_active = false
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
		_paint_key(_roll_btn, UWPalette.INK_PRIMARY, UWPalette.PAPER_WHITE) # inked stamp
		_chulbal_rect.modulate = UWPalette.PAPER_WHITE
		_roll_sub_lbl.text = tr("Roll (Enter)")
		_roll_sub_lbl.add_theme_color_override("font_color", UWPalette.PAPER_WHITE)
		if not _prev_ready_to_roll:
			roll_ready_stamped.emit()
			if not reduced_motion:
				_punch_control(_roll_btn, 1.08, 0.14)
	else:
		_paint_key(_roll_btn, UWPalette.PAPER_WHITE, UWPalette.INK_PRIMARY)
		_roll_btn.add_theme_stylebox_override("disabled", _roll_btn.get_theme_stylebox("normal"))
		_chulbal_rect.modulate = UWPalette.INK_PRIMARY
		_roll_sub_lbl.text = "%d / %d" % [match_state.queued_dirs.size(), match_state.required_steps]
		_roll_sub_lbl.add_theme_color_override("font_color", UWPalette.INK_TECHNICAL)
	_prev_ready_to_roll = ready_to_roll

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

	_faces_btn.text = tr("Faces: shown (Tab)" if practice_faces else "Faces: hidden (Tab)")
	_bot_btn.text = tr("Opponent: bot" if vs_bot else "Opponent: local player")
	var locale := TranslationServer.get_locale().substr(0, 2)
	_lang_btn.text = tr("Language: %s (L)") % LANGUAGE_NAMES.get(locale, "English")
	_motion_btn.text = tr("Motion: reduced") if reduced_motion else tr("Motion: full")
	_sound_btn.text = tr("Sound: on (M)") if sound_enabled else tr("Sound: off (M)")

	_refresh_memorize_lab(match_state, vs_bot)
	_refresh_challenge_keypad(match_state, bot_turn, is_animating)
	_refresh_question_card(match_state, vs_bot, status_msg, is_animating)


func _refresh_challenge_keypad(ms: MatchState, bot_turn: bool, is_animating: bool) -> void:
	if _challenge_keypad == null:
		return
	var show_kp := (ms.phase == MatchState.Phase.CHALLENGE_LOCKDOWN) and not bot_turn and not is_animating
	if show_kp and not _keypad_open:
		_keypad_open = true
		_question_card.visible = false
		_challenge_keypad.open_challenge(
			ms.active_challenge,
			str(ms.round_operator.get("formula", "")),
			ms.is_operator_visible(),
			reduced_motion
		)
	elif not show_kp and _keypad_open:
		_keypad_open = false
		_challenge_keypad.close_challenge()
		_question_card.visible = true
	elif not show_kp:
		_question_card.visible = true


func _refresh_memorize_lab(ms: MatchState, vs_bot: bool) -> void:
	if _memorize_lab == null:
		return
	var p := ms.active_player
	var bot_turn := vs_bot and p == 1
	var is_peek := ms.phase != MatchState.Phase.MEMORIZE and ms.peek_active_for_die >= 0 and not bot_turn
	var show_lab := (ms.phase == MatchState.Phase.MEMORIZE) or is_peek
	if show_lab != _memorize_lab.visible:
		_memorize_lab.visible = show_lab
		if show_lab:
			_lab_key = ""
			if not reduced_motion and is_inside_tree():
				_memorize_lab.modulate.a = 0.0
				var tw := _memorize_lab.create_tween()
				tw.tween_property(_memorize_lab, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			else:
				_memorize_lab.modulate.a = 1.0
	if not show_lab:
		return
	var team_for_lab := p if is_peek else (0 if vs_bot else p)
	var cfg := ms.get_round_config()
	var distinct := 3 if ms.elite_mode else int(cfg["nets"])
	var op_str := str(ms.round_operator.get("formula", "")) if ms.is_operator_visible() else ""
	var lkey := "%d|%d|%d|%s|%s|%s" % [ms.round_number, team_for_lab, ms.peek_active_for_die, str(is_peek), op_str, TranslationServer.get_locale()]
	if lkey == _lab_key:
		return
	var new_round := ms.round_number != _lab_round
	_lab_round = ms.round_number
	_lab_key = lkey
	if is_peek:
		_memorize_lab.set_fold(0.0)
	var dice_arr: Array = ms.dice_states[team_for_lab] if is_peek else ms.initial_nets[team_for_lab]
	var sel := ms.peek_active_for_die if is_peek else (0 if new_round else _memorize_lab._active_idx)
	_memorize_lab.set_net_context(dice_arr, sel, team_for_lab, distinct, op_str, is_peek)


func _refresh_timer(phase: int, time_left: float) -> void:
	if phase != _timer_phase or time_left > _timer_total:
		_timer_phase = phase
		_timer_total = maxf(time_left, 0.01)
	var timed := phase == MatchState.Phase.MEMORIZE or phase == MatchState.Phase.SELECT_AND_PATH
	_timer_lbl.text = ("%.1fs" % maxf(0.0, time_left)) if timed else "—"
	_timer_bar.value = clampf(time_left / _timer_total, 0.0, 1.0) * 100.0 if timed else 0.0
	var low := timed and time_left <= 5.0
	_timer_lbl.add_theme_color_override("font_color", UWPalette.FLEET_CRIMSON if low else UWPalette.INK_PRIMARY)
	if low and time_left > 0.0:
		var sec := ceili(time_left)
		if sec != _last_urgent_sec:
			_last_urgent_sec = sec
			if not reduced_motion and is_inside_tree():
				_punch_control(_timer_lbl, 1.18, 0.14)
			timer_urgent_tick.emit()
	else:
		_last_urgent_sec = -1


func _play_step_slot_flip(final_steps: int) -> void:
	if _step_flip_tw != null and _step_flip_tw.is_valid():
		_step_flip_tw.kill()
	if reduced_motion or not is_inside_tree():
		_step_flip_active = false
		_step_num_lbl.text = "[%d]" % final_steps
		return
	_step_flip_active = true
	_step_flip_tw = create_tween()
	for fake in [3, 5, 4]:
		_step_flip_tw.tween_callback(func() -> void: _step_num_lbl.text = "[%d]" % fake)
		_step_flip_tw.tween_interval(0.055)
	_step_flip_tw.tween_callback(func() -> void:
		_step_flip_active = false
		_step_num_lbl.text = "[%d]" % final_steps
		if is_inside_tree():
			_punch_control(_step_num_lbl, 1.22, 0.12)
	)


func _refresh_team(t: int, ms: MatchState, vs_bot: bool, is_animating: bool) -> void:
	var col := _team_col(t)
	var over := ms.phase == MatchState.Phase.ROUND_OVER or ms.phase == MatchState.Phase.MATCH_OVER
	var active := t == ms.active_player and not over
	var panel := _team_panels[t]
	if _needs_paint(panel, "active" if active else "idle"):
		# Active sheet: its top rule is inked in the team colour, plus the stamp.
		panel.add_theme_stylebox_override("panel", _sheet_box(col if active else UWPalette.INK_PRIMARY, 6 if active else 4))
	if active != _prev_turn_active[t]:
		_prev_turn_active[t] = active
		if active:
			_stamp_slam(_turn_lbls[t], -2.2)
		else:
			if _turn_lbls[t].has_meta("stamp_tw"):
				var prev_st: Tween = _turn_lbls[t].get_meta("stamp_tw")
				if prev_st != null and prev_st.is_valid():
					prev_st.kill()
			_turn_lbls[t].modulate.a = 0.0
			_turn_lbls[t].scale = Vector2.ONE
			_turn_lbls[t].rotation_degrees = 0.0
	_name_lbls[t].text = tr("Bot" if vs_bot and t == 1 else TEAM_NAMES[t])
	_target_lbls[t].text = tr("of %d") % MatchState.TARGET_SCORE
	_first_to_lbls[t].text = tr("first to %d") % MatchState.TARGET_ROUND_WINS

	var score: int = ms.scores[t]
	_score_lbls[t].text = "%+d" % score
	if _prev_scores[t] != -999 and score != _prev_scores[t] and ms.phase != MatchState.Phase.MEMORIZE:
		if score > _prev_scores[t]:
			tally_drawn.emit()
		if not reduced_motion:
			_punch_control(_score_lbls[t], 1.28, 0.18)
	_prev_scores[t] = score
	_tallies[t].set_state(score, col, reduced_motion)
	var boxes: Array[TickBox] = _round_boxes[t]
	for i in range(boxes.size()):
		boxes[i].set_state(i < ms.round_wins[t], col, reduced_motion)

	var held: Array = ms.perks[t]
	_shown_perks[t] = held.duplicate()
	var can_act := t == ms.active_player and not is_animating and not (vs_bot and t == 1)
	var pbs: Array[Button] = _perk_btns[t]
	for s in range(pbs.size()):
		var pb := pbs[s]
		if s < held.size():
			var pk: int = held[s]
			pb.text = tr(PerkSystem.display_name(pk))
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


func _punch_control(ctrl: Control, peak_scale: float = 1.25, dur: float = 0.18) -> void:
	if ctrl.has_meta("punch_tw"):
		var prev: Tween = ctrl.get_meta("punch_tw")
		if prev != null and prev.is_valid():
			prev.kill()
	ctrl.pivot_offset = ctrl.size * 0.5
	ctrl.scale = Vector2(peak_scale, peak_scale)
	var tw := ctrl.create_tween()
	ctrl.set_meta("punch_tw", tw)
	tw.tween_property(ctrl, "scale", Vector2.ONE, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _stamp_slam(ctrl: Control, tilt_deg: float = -2.2) -> void:
	if ctrl.has_meta("stamp_tw"):
		var prev: Tween = ctrl.get_meta("stamp_tw")
		if prev != null and prev.is_valid():
			prev.kill()
	ctrl.pivot_offset = ctrl.size * 0.5
	if reduced_motion or not is_inside_tree():
		ctrl.scale = Vector2.ONE
		ctrl.rotation_degrees = tilt_deg
		ctrl.modulate.a = 1.0
		return
	ctrl.scale = Vector2(1.26, 1.26)
	ctrl.rotation_degrees = tilt_deg * 2.0
	ctrl.modulate.a = 0.0
	var tw := ctrl.create_tween().set_parallel(true)
	ctrl.set_meta("stamp_tw", tw)
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "rotation_degrees", tilt_deg, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "modulate:a", 1.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func show_outcome_stamp(bottom_sym: int, tile_sym: int, delta: int, team_idx: int) -> void:
	if _outcome_stamp == null or not is_inside_tree():
		return
	if _outcome_tw != null and _outcome_tw.is_valid():
		_outcome_tw.kill()

	var col := _team_col(team_idx) if delta > 0 else (UWPalette.FLEET_CRIMSON if delta < 0 else UWPalette.INK_TECHNICAL)
	var tag := tr("Win (+1)") if delta > 0 else (tr("Lose (-1)") if delta < 0 else tr("Draw (0)"))
	_outcome_mark.set_verdict(delta, col)
	_outcome_cube_icon.texture = _rps_textures.get(bottom_sym, null)
	_outcome_slab_icon.texture = _rps_textures.get(tile_sym, null)
	_outcome_lbl.text = tag
	_outcome_lbl.add_theme_color_override("font_color", col)
	_outcome_stamp.add_theme_stylebox_override("panel", UWPalette.make_box(UWPalette.PAPER_WHITE, col, 2, 0, 22, 12))
	_outcome_stamp.visible = true
	_outcome_stamp.reset_size()
	_stamp_slam(_outcome_stamp, -2.0)

	_outcome_tw = create_tween()
	_outcome_tw.tween_interval(0.25 if reduced_motion else 0.55)
	_outcome_tw.tween_property(_outcome_stamp, "modulate:a", 0.0, 0.10 if reduced_motion else 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_outcome_tw.tween_callback(func() -> void: _outcome_stamp.visible = false)


func show_cutin(title: String, subtitle: String, accent: Color = UWPalette.INK_PRIMARY) -> void:
	if _cutin_host == null or not is_inside_tree():
		return
	if _cutin_tw != null and _cutin_tw.is_valid():
		_cutin_tw.kill()

	_cutin_strip.accent = accent
	_cutin_strip.queue_redraw()
	_cutin_title.text = title
	_cutin_sub.text = subtitle
	_cutin_sub.add_theme_color_override("font_color", accent)
	_cutin_host.visible = true

	_cutin_tw = create_tween()
	if reduced_motion:
		_cutin_strip.position.x = 0.0
		_cutin_strip.modulate.a = 0.0
		_cutin_tw.tween_property(_cutin_strip, "modulate:a", 1.0, 0.08)
		_cutin_tw.tween_interval(0.22)
		_cutin_tw.tween_property(_cutin_strip, "modulate:a", 0.0, 0.10)
	else:
		_cutin_strip.position.x = -120.0
		_cutin_strip.modulate.a = 0.0
		_cutin_tw.tween_property(_cutin_strip, "position:x", 0.0, 0.16).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
		_cutin_tw.parallel().tween_property(_cutin_strip, "modulate:a", 1.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_cutin_tw.tween_interval(0.48)
		_cutin_tw.tween_property(_cutin_strip, "position:x", 120.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_cutin_tw.parallel().tween_property(_cutin_strip, "modulate:a", 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_cutin_tw.tween_callback(func() -> void: _cutin_host.visible = false)


func _rebuild_speech_arrows(queued: Array[Vector2i], req: int, arrow_col: Color) -> void:
	if queued.size() < _consumed_steps:
		_consumed_steps = 0
	var key := "%s|%d|%s" % [str(queued), req, arrow_col.to_html()]
	if key == _arrow_key:
		return
	_arrow_key = key
	var grew := queued.size() > _prev_arrow_count
	_prev_arrow_count = queued.size()
	_arrow_slots.clear()
	for child in _arrow_hbox.get_children():
		child.queue_free()

	for i in range(req):
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(30, 30)
		if i < _consumed_steps:
			slot.modulate.a = 0.30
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
			if grew and i == queued.size() - 1 and not reduced_motion:
				tex_r.scale = Vector2(0.55, 0.55)
				var tw := tex_r.create_tween()
				tw.tween_property(tex_r, "scale", Vector2.ONE, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			# Empty answer box with its printed step number.
			slot.add_theme_stylebox_override(
				"panel", UWPalette.make_box(UWPalette.PAPER_WHITE, Color(UWPalette.INK_TECHNICAL, 0.5), 1, 0, 2, 2)
			)
			var num := _label(str(i + 1), _font_print, T_BODY, UWPalette.INK_TECHNICAL)
			num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			slot.add_child(num)
		_arrow_hbox.add_child(slot)
		_arrow_slots.append(slot)


func _refresh_question_card(ms: MatchState, vs_bot: bool, status_msg: String, is_animating: bool) -> void:
	if ms.phase != _prev_card_phase:
		var had_prev := _prev_card_phase != -1
		_prev_card_phase = ms.phase
		if had_prev and not reduced_motion and is_inside_tree() and _question_body != null:
			if _question_body.has_meta("slip_tw"):
				var prev_slip: Tween = _question_body.get_meta("slip_tw")
				if prev_slip != null and prev_slip.is_valid():
					prev_slip.kill()
			_question_body.pivot_offset = _question_body.size * 0.5
			_question_body.modulate.a = 0.0
			_question_body.scale = Vector2(0.985, 0.985)
			var tw := _question_body.create_tween().set_parallel(true)
			_question_body.set_meta("slip_tw", tw)
			tw.tween_property(_question_body, "modulate:a", 1.0, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(_question_body, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var p := ms.active_player
	var held: Array = ms.perks[p]
	var bot_turn := vs_bot and p == 1 # the bot resolves its own challenge/reaction in arena_match
	var actions: Array = [] # each: [label, Callable, is_primary]
	var cfg := ms.get_round_config()
	_phase_over.text = tr("Round %d of %d, %s") % [ms.round_number, MatchState.MAX_ROUNDS, tr(str(cfg["name"]))]
	var op_formula := str(ms.round_operator.get("formula", ""))
	var show_op_hint := ms.is_operator_visible() and op_formula != "" and (_memorize_lab == null or not _memorize_lab.visible)
	_op_hint_lbl.visible = show_op_hint
	if show_op_hint:
		_op_hint_lbl.text = op_formula

	match ms.phase:
		MatchState.Phase.MEMORIZE:
			_phase_title.text = tr("Memorize your fleet.")
			_phase_body.text = tr("Study every cube face now. They are hidden once you lock in.")
			actions.append([tr("Lock in (Space)"), func() -> void: lock_in_memorize_requested.emit(), true])
		MatchState.Phase.SELECT_AND_PATH:
			var who: String = "Bot" if bot_turn else TEAM_NAMES[p]
			_phase_title.text = tr("%s to move.") % tr(who)
			# The match loop's live hint ("Queue 4 steps…", last result) is the most specific copy here.
			_phase_body.text = status_msg if status_msg != "" else tr("Queue exactly %d steps, then press 출발.") % ms.required_steps
		MatchState.Phase.CHALLENGE_LOCKDOWN:
			_phase_title.text = tr("Challenge cell.")
			_phase_body.text = ""
		MatchState.Phase.REACTION_WINDOW:
			_phase_title.text = tr("Landing reaction.")
			_phase_body.text = tr("Shield the result, or tip the cube 90° with Pivot, before the score locks.")
			if not bot_turn:
				if held.has(PerkSystem.Perk.SHIELD):
					actions.append([tr("Use Shield"), func() -> void: perk_requested.emit(PerkSystem.Perk.SHIELD), false])
				if held.has(PerkSystem.Perk.PIVOT):
					for item in [["↑", DiceState.DIR_NORTH], ["↓", DiceState.DIR_SOUTH],
							["←", DiceState.DIR_WEST], ["→", DiceState.DIR_EAST]]:
						var d_vec: Vector2i = item[1]
						actions.append([tr("Pivot %s") % item[0], func() -> void: pivot_dir_requested.emit(d_vec), false])
				actions.append([tr("Lock the score"), func() -> void: skip_reaction_requested.emit(), true])
		MatchState.Phase.ROUND_OVER:
			_phase_title.text = tr("%s wins the round.") % tr(TEAM_NAMES[ms.last_round_winner])
			_phase_body.text = tr("Rounds so far: Red %d, Blue %d.") % [ms.round_wins[0], ms.round_wins[1]]
			actions.append([tr("Next round (Enter)"), func() -> void: next_round_requested.emit(), true])
		MatchState.Phase.MATCH_OVER:
			_phase_over.text = "Q.E.D. ■"
			_phase_title.text = tr("%s wins the match.") % tr(TEAM_NAMES[ms.match_winner])
			_phase_body.text = tr("Final rounds: Red %d, Blue %d.") % [ms.round_wins[0], ms.round_wins[1]]
			actions.append([tr("New match"), func() -> void: restart_match_requested.emit(), true])

	# Memorize and path phases already say what status_msg says; elsewhere it carries the last result.
	_status_lbl.text = status_msg
	_status_lbl.visible = status_msg != "" and ms.phase != MatchState.Phase.MEMORIZE and ms.phase != MatchState.Phase.SELECT_AND_PATH
	_phase_rule.visible = _status_lbl.visible or (not actions.is_empty() and not is_animating)

	var key := "%d|%s|%s|%s|%s" % [ms.phase, str(held), str(is_animating), str(bot_turn), TranslationServer.get_locale()]
	if key == _actions_key:
		return
	_actions_key = key
	for c in _phase_actions.get_children():
		c.queue_free()
	if is_animating:
		return
	# Exam answer choices ① ② …: they are real alternatives, so the numbering carries meaning.
	for i in range(actions.size()):
		var a: Array = actions[i]
		var b := _key(a[0])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var primary: bool = a[2]
		if primary:
			_paint_key(b, UWPalette.INK_PRIMARY, UWPalette.PAPER_WHITE) # the stamped answer
		for state in ["normal", "hover", "pressed", "disabled"]:
			(b.get_theme_stylebox(state) as StyleBoxFlat).content_margin_left = 48
		var mark := ChoiceMark.new(i + 1, _font_print, UWPalette.PAPER_WHITE if primary else UWPalette.INK_PRIMARY)
		mark.position = Vector2(12, 8)
		b.add_child(mark)
		b.pressed.connect(a[1])
		_phase_actions.add_child(b)
