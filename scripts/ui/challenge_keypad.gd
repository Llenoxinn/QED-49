class_name ChallengeKeypad
extends PanelContainer

signal submitted(is_correct: bool)
signal key_pressed()
signal urgent_tick()

const CHALLENGE_SECONDS := 15.0

var reduced_motion: bool = false

var _font_print: Font
var _font_bold: Font
var _font_hand: Font

var _title_lbl: Label
var _cat_lbl: Label
var _timer_lbl: Label
var _timer_bar: ProgressBar
var _op_lbl: Label
var _prompt_lbl: Label
var _expr_lbl: Label
var _answer_box: PanelContainer
var _input_lbl: Label
var _verdict_lbl: Label
var _pad_btns: Array[Button] = []
var _submit_btn: Button

var _problem: Dictionary = {}
var _input_text: String = ""
var _time_left: float = CHALLENGE_SECONDS
var _accepting_input: bool = false
var _last_urgent_sec: int = -1
var _last_result: bool = false
var _verdict_tw: Tween
var _shake_tw: Tween


func _ready() -> void:
	_font_print = UWPalette.font_print()
	_font_bold = UWPalette.font_print_bold()
	_font_hand = UWPalette.font_hand()
	var sb := UWPalette.make_box(UWPalette.PAPER_WHITE, UWPalette.INK_PRIMARY, 1, 0, 18, 14)
	sb.border_width_top = 6
	sb.border_color = UWPalette.INK_PRIMARY
	add_theme_stylebox_override("panel", sb)
	custom_minimum_size = Vector2(380, 0)
	_build_ui()


func _build_ui() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)

	_title_lbl = _lbl(tr("Challenge cell."), _font_bold, 22, UWPalette.INK_PRIMARY)
	head.add_child(_title_lbl)

	_cat_lbl = _lbl("", _font_print, 16, UWPalette.INK_TECHNICAL)
	_cat_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cat_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(_cat_lbl)

	_timer_lbl = _lbl("15.0s", _font_bold, 22, UWPalette.INK_PRIMARY)
	head.add_child(_timer_lbl)

	_timer_bar = ProgressBar.new()
	_timer_bar.show_percentage = false
	_timer_bar.custom_minimum_size = Vector2(0, 7)
	_timer_bar.add_theme_stylebox_override(
		"background", UWPalette.make_box(Color(0, 0, 0, 0), Color(UWPalette.INK_TECHNICAL, 0.45), 1, 0, 0, 0)
	)
	_timer_bar.add_theme_stylebox_override(
		"fill", UWPalette.make_box(UWPalette.INK_PRIMARY, UWPalette.INK_PRIMARY, 0, 0, 0, 0)
	)
	v.add_child(_timer_bar)

	_op_lbl = _lbl("", _font_bold, 18, UWPalette.INK_PRIMARY)
	_op_lbl.visible = false
	v.add_child(_op_lbl)

	_prompt_lbl = _lbl("", _font_print, 18, UWPalette.INK_TECHNICAL)
	_prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_prompt_lbl)

	_expr_lbl = _lbl("", _font_bold, 26, UWPalette.INK_PRIMARY)
	_expr_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_expr_lbl)

	_answer_box = PanelContainer.new()
	_answer_box.add_theme_stylebox_override("panel", UWPalette.make_box(UWPalette.DESK_PAPER, UWPalette.INK_PRIMARY, 2, 0, 14, 6))
	v.add_child(_answer_box)

	var ans_row := HBoxContainer.new()
	ans_row.add_theme_constant_override("separation", 8)
	_answer_box.add_child(ans_row)

	_input_lbl = _lbl("_", _font_hand, 34, UWPalette.INK_PRIMARY)
	_input_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ans_row.add_child(_input_lbl)

	_verdict_lbl = _lbl("", _font_hand, 22, UWPalette.INK_PRIMARY)
	_verdict_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_verdict_lbl.visible = false
	ans_row.add_child(_verdict_lbl)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	v.add_child(grid)

	var labels := ["7", "8", "9", "4", "5", "6", "1", "2", "3", "−", "0", "CLR"]
	for tok in labels:
		var b := _pad_button(tok)
		b.pressed.connect(_on_pad_token.bind(tok))
		grid.add_child(b)
		_pad_btns.append(b)

	_submit_btn = _pad_button(tr("Submit (Enter)"))
	_submit_btn.custom_minimum_size = Vector2(0, 44)
	_paint_button(_submit_btn, true)
	_submit_btn.pressed.connect(submit_now)
	v.add_child(_submit_btn)


func _lbl(text: String, font: Font, px: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	if font != null:
		l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	return l


func _pad_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 42)
	b.add_theme_font_override("font", _font_bold)
	b.add_theme_font_size_override("font_size", 20)
	_paint_button(b, false)
	return b


func _paint_button(b: Button, primary: bool) -> void:
	var fill := UWPalette.INK_PRIMARY if primary else UWPalette.PAPER_WHITE
	var ink := UWPalette.PAPER_WHITE if primary else UWPalette.INK_PRIMARY
	b.add_theme_stylebox_override("normal", UWPalette.make_box(fill, UWPalette.INK_PRIMARY, 1, 2, 10, 4))
	b.add_theme_stylebox_override("hover", UWPalette.make_box(fill.darkened(0.08), UWPalette.INK_PRIMARY, 2, 2, 10, 4))
	b.add_theme_stylebox_override("pressed", UWPalette.make_box(UWPalette.INK_PRIMARY, UWPalette.INK_PRIMARY, 1, 2, 10, 4))
	b.add_theme_stylebox_override("disabled", UWPalette.make_box(UWPalette.PAPER_WHITE, Color(UWPalette.INK_TECHNICAL, 0.35), 1, 2, 10, 4))
	for slot in ["font_color", "font_hover_color", "font_focus_color"]:
		b.add_theme_color_override(slot, ink)
	b.add_theme_color_override("font_pressed_color", UWPalette.PAPER_WHITE)
	b.add_theme_color_override("font_disabled_color", Color(UWPalette.INK_TECHNICAL, 0.55))


func open_challenge(problem: Dictionary, op_formula: String, op_visible: bool, p_reduced: bool) -> void:
	if _verdict_tw != null and _verdict_tw.is_valid():
		_verdict_tw.kill()
	if _shake_tw != null and _shake_tw.is_valid():
		_shake_tw.kill()
	reduced_motion = p_reduced
	_problem = problem.duplicate(true)
	_input_text = ""
	_time_left = CHALLENGE_SECONDS
	_accepting_input = true
	_last_urgent_sec = -1
	_last_result = false

	_title_lbl.text = tr("Challenge cell.")
	_cat_lbl.text = tr(str(_problem.get("category_key", "Binary Operator")))
	_op_lbl.text = op_formula
	_op_lbl.visible = op_visible and op_formula != ""
	_prompt_lbl.text = tr(str(_problem.get("prompt_key", "Evaluate the expression:")))
	_expr_lbl.text = str(_problem.get("expression", ""))
	_submit_btn.text = tr("Submit (Enter)")

	_verdict_lbl.visible = false
	_answer_box.position.x = 0.0
	for b in _pad_btns:
		b.disabled = false
	_submit_btn.disabled = false
	_update_input_display()
	_refresh_timer_ui()

	visible = true
	if not reduced_motion and is_inside_tree():
		modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 1.0, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		modulate.a = 1.0


func close_challenge() -> void:
	if _verdict_tw != null and _verdict_tw.is_valid():
		_verdict_tw.kill()
	if _shake_tw != null and _shake_tw.is_valid():
		_shake_tw.kill()
	_accepting_input = false
	visible = false


func is_active() -> bool:
	return visible and _accepting_input


func get_input_text() -> String:
	return _input_text


func get_last_result() -> bool:
	return _last_result


func _process(delta: float) -> void:
	if not visible or not _accepting_input:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		_time_left = 0.0
		_refresh_timer_ui()
		submit_now()
		return
	_refresh_timer_ui()
	if _time_left <= 5.0:
		var sec := ceili(_time_left)
		if sec != _last_urgent_sec:
			_last_urgent_sec = sec
			if not reduced_motion and is_inside_tree():
				_timer_lbl.pivot_offset = _timer_lbl.size * 0.5
				_timer_lbl.scale = Vector2(1.18, 1.18)
				var tw := _timer_lbl.create_tween()
				tw.tween_property(_timer_lbl, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			urgent_tick.emit()


func _refresh_timer_ui() -> void:
	_timer_lbl.text = "%.1fs" % maxf(0.0, _time_left)
	_timer_bar.value = clampf(_time_left / CHALLENGE_SECONDS, 0.0, 1.0) * 100.0
	var low := _time_left <= 5.0
	_timer_lbl.add_theme_color_override("font_color", UWPalette.FLEET_CRIMSON if low else UWPalette.INK_PRIMARY)


func _on_pad_token(tok: String) -> void:
	if tok == "−":
		toggle_sign()
	elif tok == "CLR":
		clear_input()
	else:
		press_digit(tok)


func press_digit(d: String) -> void:
	if not _accepting_input:
		return
	var digits_only := _input_text.lstrip("-")
	if digits_only.length() >= 4:
		return
	if _input_text == "0":
		_input_text = d
	elif _input_text == "-0":
		_input_text = "-" + d
	else:
		_input_text += d
	_update_input_display()
	key_pressed.emit()


func toggle_sign() -> void:
	if not _accepting_input:
		return
	if _input_text.begins_with("-"):
		_input_text = _input_text.substr(1)
	else:
		_input_text = "-" + _input_text
	_update_input_display()
	key_pressed.emit()


func backspace() -> void:
	if not _accepting_input or _input_text.is_empty():
		return
	_input_text = _input_text.substr(0, _input_text.length() - 1)
	_update_input_display()
	key_pressed.emit()


func clear_input() -> void:
	if not _accepting_input:
		return
	_input_text = ""
	_update_input_display()
	key_pressed.emit()


func _update_input_display() -> void:
	_input_lbl.text = "_" if _input_text.is_empty() else _input_text


func submit_now() -> void:
	if not _accepting_input:
		return
	_accepting_input = false
	for b in _pad_btns:
		b.disabled = true
	_submit_btn.disabled = true

	var correct := ChallengeBank.check_answer(_problem, _input_text)
	_last_result = correct
	var ans := int(_problem.get("answer", 0))
	_verdict_lbl.visible = true
	if correct:
		_verdict_lbl.text = tr("Correct! +1 Perk")
		_verdict_lbl.add_theme_color_override("font_color", UWPalette.FLEET_COBALT)
	else:
		_verdict_lbl.text = tr("Missed (%d)") % ans
		_verdict_lbl.add_theme_color_override("font_color", UWPalette.FLEET_CRIMSON)
		if not reduced_motion and is_inside_tree():
			var base_x := _answer_box.position.x
			_shake_tw = create_tween()
			_shake_tw.tween_property(_answer_box, "position:x", base_x - 7.0, 0.04)
			_shake_tw.tween_property(_answer_box, "position:x", base_x + 7.0, 0.04)
			_shake_tw.tween_property(_answer_box, "position:x", base_x - 4.0, 0.04)
			_shake_tw.tween_property(_answer_box, "position:x", base_x, 0.04)

	if not is_inside_tree():
		return
	_verdict_tw = create_tween()
	_verdict_tw.tween_interval(0.20 if reduced_motion else 0.55)
	_verdict_tw.tween_callback(func() -> void:
		if is_inside_tree():
			submitted.emit(correct)
	)


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not _accepting_input or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var kc: int = event.keycode
	if kc >= KEY_0 and kc <= KEY_9:
		press_digit(str(kc - KEY_0))
		get_viewport().set_input_as_handled()
	elif kc >= KEY_KP_0 and kc <= KEY_KP_9:
		press_digit(str(kc - KEY_KP_0))
		get_viewport().set_input_as_handled()
	elif kc == KEY_MINUS or kc == KEY_KP_SUBTRACT:
		toggle_sign()
		get_viewport().set_input_as_handled()
	elif kc == KEY_BACKSPACE:
		backspace()
		get_viewport().set_input_as_handled()
	elif kc == KEY_ESCAPE:
		clear_input()
		get_viewport().set_input_as_handled()
	elif kc == KEY_ENTER or kc == KEY_KP_ENTER:
		submit_now()
		get_viewport().set_input_as_handled()
