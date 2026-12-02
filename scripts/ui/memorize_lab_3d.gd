class_name MemorizeLab3D
extends PanelContainer

signal cube_inspected(die_idx: int)
signal fold_toggled()

const FACE_KEYS: Array[String] = ["top", "bottom", "north", "south", "east", "west"]
const FACE_CHIPS: Dictionary = {
	"top": "T",
	"bottom": "B",
	"north": "N",
	"south": "S",
	"east": "E",
	"west": "W",
}
const WORN_DECAL := preload("res://assets/shaders/worn_decal.gdshader")
const FACE_SHADER := preload("res://assets/shaders/plaster_cube_face.gdshader")

var reduced_motion: bool = false
var fold_amount: float = 0.0

var _font_print: Font
var _font_bold: Font
var _rps_textures: Dictionary = {}

var _title_lbl: Label
var _share_lbl: Label
var _op_lbl: Label
var _cube_btns: Array[Button] = []
var _slider: HSlider
var _fold_btn: Button
var _anchor_lbl: Label
var _anchor_btns: Dictionary = {} # key -> Button

var _viewport_container: SubViewportContainer
var _viewport: SubViewport
var _orbit_yaw: Node3D
var _orbit_pitch: Node3D
var _net_root: Node3D
var _hinges: Dictionary = {} # key -> Node3D
var _face_mats: Dictionary = {} # key -> ShaderMaterial
var _icon_mats: Dictionary = {} # key -> ShaderMaterial
var _anchor_rings: Dictionary = {} # key -> MeshInstance3D
var _anchor_mat: StandardMaterial3D

var _dice_list: Array = []
var _active_idx: int = 0
var _team_idx: int = 0
var _distinct_nets: int = 1
var _is_peek: bool = false
var _anchored_faces: Dictionary = {} # key -> bool
var _fold_tw: Tween
var _dragging: bool = false


func _ready() -> void:
	_font_print = UWPalette.font_print()
	_font_bold = UWPalette.font_print_bold()
	_rps_textures = {
		DiceState.Symbol.ROCK: load("res://assets/icons/rps_rock.svg"),
		DiceState.Symbol.PAPER: load("res://assets/icons/rps_paper.svg"),
		DiceState.Symbol.SCISSORS: load("res://assets/icons/rps_scissors.svg"),
	}
	var sb := UWPalette.make_box(UWPalette.PAPER_WHITE, UWPalette.INK_PRIMARY, 1, 0, 16, 12)
	sb.border_width_top = 4
	add_theme_stylebox_override("panel", sb)
	custom_minimum_size = Vector2(380, 0)
	_build_ui()
	_build_3d_rig()
	set_fold(0.0)


func set_reduced_motion(val: bool) -> void:
	reduced_motion = val


func _build_ui() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	add_child(v)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	v.add_child(head)

	_title_lbl = Label.new()
	_title_lbl.text = tr("Cube net")
	_title_lbl.add_theme_font_override("font", _font_bold)
	_title_lbl.add_theme_font_size_override("font_size", 20)
	_title_lbl.add_theme_color_override("font_color", UWPalette.INK_PRIMARY)
	head.add_child(_title_lbl)

	_share_lbl = Label.new()
	_share_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_share_lbl.add_theme_font_override("font", _font_print)
	_share_lbl.add_theme_font_size_override("font_size", 16)
	_share_lbl.add_theme_color_override("font_color", UWPalette.INK_TECHNICAL)
	head.add_child(_share_lbl)

	var numerals := ["I", "II", "III"]
	for i in range(MatchState.FLEET_SIZE):
		var cb := _chip_button(numerals[i], Vector2(38, 30))
		cb.pressed.connect(func() -> void:
			_active_idx = i
			_refresh_faces()
			cube_inspected.emit(i)
		)
		head.add_child(cb)
		_cube_btns.append(cb)

	_op_lbl = Label.new()
	_op_lbl.add_theme_font_override("font", _font_bold)
	_op_lbl.add_theme_font_size_override("font_size", 18)
	_op_lbl.add_theme_color_override("font_color", UWPalette.INK_PRIMARY)
	_op_lbl.visible = false
	v.add_child(_op_lbl)

	var vp_frame := PanelContainer.new()
	vp_frame.add_theme_stylebox_override("panel", UWPalette.make_box(UWPalette.DESK_PAPER, UWPalette.INK_TECHNICAL, 1, 0, 1, 1))
	v.add_child(vp_frame)

	_viewport_container = SubViewportContainer.new()
	_viewport_container.custom_minimum_size = Vector2(344, 174)
	_viewport_container.stretch = true
	_viewport_container.gui_input.connect(_on_viewport_gui_input)
	vp_frame.add_child(_viewport_container)

	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_2X
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport_container.add_child(_viewport)

	var ctrl_row := HBoxContainer.new()
	ctrl_row.add_theme_constant_override("separation", 8)
	v.add_child(ctrl_row)

	_slider = HSlider.new()
	_slider.min_value = 0.0
	_slider.max_value = 1.0
	_slider.step = 0.01
	_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_slider.focus_mode = Control.FOCUS_NONE
	_slider.value_changed.connect(func(val: float) -> void:
		if _fold_tw != null and _fold_tw.is_valid():
			_fold_tw.kill()
		_apply_fold(val)
	)
	ctrl_row.add_child(_slider)

	_fold_btn = _chip_button(tr("Fold (F)"), Vector2(118, 32))
	_fold_btn.pressed.connect(func() -> void:
		toggle_fold()
		fold_toggled.emit()
	)
	ctrl_row.add_child(_fold_btn)

	var anchor_row := HBoxContainer.new()
	anchor_row.add_theme_constant_override("separation", 5)
	v.add_child(anchor_row)

	_anchor_lbl = Label.new()
	_anchor_lbl.text = tr("Anchor")
	_anchor_lbl.add_theme_font_override("font", _font_print)
	_anchor_lbl.add_theme_font_size_override("font_size", 16)
	_anchor_lbl.add_theme_color_override("font_color", UWPalette.INK_TECHNICAL)
	_anchor_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	anchor_row.add_child(_anchor_lbl)

	for key in FACE_KEYS:
		var ab := _chip_button(str(FACE_CHIPS[key]), Vector2(34, 28))
		ab.pressed.connect(func() -> void: _toggle_anchor(key))
		anchor_row.add_child(ab)
		_anchor_btns[key] = ab


func _chip_button(label_text: String, min_sz: Vector2) -> Button:
	var b := Button.new()
	b.text = label_text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = min_sz
	b.add_theme_font_override("font", _font_print)
	b.add_theme_font_size_override("font_size", 16)
	_paint_chip(b, false)
	return b


func _paint_chip(b: Button, active: bool) -> void:
	var fill := UWPalette.team_ink(_team_idx) if active else UWPalette.PAPER_WHITE
	var ink := UWPalette.PAPER_WHITE if active else UWPalette.INK_PRIMARY
	b.add_theme_stylebox_override("normal", UWPalette.make_box(fill, UWPalette.INK_PRIMARY, 1, 2, 6, 2))
	b.add_theme_stylebox_override("hover", UWPalette.make_box(fill.darkened(0.07), UWPalette.INK_PRIMARY, 2, 2, 6, 2))
	b.add_theme_stylebox_override("pressed", UWPalette.make_box(UWPalette.INK_PRIMARY, UWPalette.INK_PRIMARY, 1, 2, 6, 2))
	b.add_theme_stylebox_override("disabled", UWPalette.make_box(UWPalette.PAPER_WHITE, Color(UWPalette.INK_TECHNICAL, 0.35), 1, 2, 6, 2))
	for slot in ["font_color", "font_hover_color", "font_focus_color"]:
		b.add_theme_color_override(slot, ink)
	b.add_theme_color_override("font_pressed_color", UWPalette.PAPER_WHITE)
	b.add_theme_color_override("font_disabled_color", Color(UWPalette.INK_TECHNICAL, 0.55))


func _build_3d_rig() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = UWPalette.DESK_PAPER
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.25
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	world_env.environment = env
	_viewport.add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -35.0, 0.0)
	sun.light_energy = 0.85
	_viewport.add_child(sun)

	_orbit_yaw = Node3D.new()
	_orbit_yaw.rotation_degrees = Vector3(0.0, 22.0, 0.0)
	_viewport.add_child(_orbit_yaw)

	_orbit_pitch = Node3D.new()
	_orbit_pitch.rotation_degrees = Vector3(-38.0, 0.0, 0.0)
	_orbit_yaw.add_child(_orbit_pitch)

	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 34.0
	cam.position = Vector3(0.0, 0.0, 5.4)
	_orbit_pitch.add_child(cam)

	_net_root = Node3D.new()
	_net_root.name = "NetRoot"
	_viewport.add_child(_net_root)

	_anchor_mat = StandardMaterial3D.new()
	_anchor_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_anchor_mat.albedo_color = UWPalette.team_ink(_team_idx)

	var top_panel := _create_face_panel("top")
	_net_root.add_child(top_panel)

	var north_h := Node3D.new()
	north_h.name = "NorthHinge"
	north_h.position = Vector3(0.0, 0.0, -0.5)
	_net_root.add_child(north_h)
	var north_p := _create_face_panel("north")
	north_p.position = Vector3(0.0, 0.0, -0.5)
	north_h.add_child(north_p)
	_hinges["north"] = north_h

	var south_h := Node3D.new()
	south_h.name = "SouthHinge"
	south_h.position = Vector3(0.0, 0.0, 0.5)
	_net_root.add_child(south_h)
	var south_p := _create_face_panel("south")
	south_p.position = Vector3(0.0, 0.0, 0.5)
	south_h.add_child(south_p)
	_hinges["south"] = south_h

	var east_h := Node3D.new()
	east_h.name = "EastHinge"
	east_h.position = Vector3(0.5, 0.0, 0.0)
	_net_root.add_child(east_h)
	var east_p := _create_face_panel("east")
	east_p.position = Vector3(0.5, 0.0, 0.0)
	east_h.add_child(east_p)
	_hinges["east"] = east_h

	var west_h := Node3D.new()
	west_h.name = "WestHinge"
	west_h.position = Vector3(-0.5, 0.0, 0.0)
	_net_root.add_child(west_h)
	var west_p := _create_face_panel("west")
	west_p.position = Vector3(-0.5, 0.0, 0.0)
	west_h.add_child(west_p)
	_hinges["west"] = west_h

	var bottom_h := Node3D.new()
	bottom_h.name = "BottomHinge"
	bottom_h.position = Vector3(0.0, 0.0, 1.0)
	south_h.add_child(bottom_h)
	var bottom_p := _create_face_panel("bottom")
	bottom_p.position = Vector3(0.0, 0.0, 0.5)
	bottom_h.add_child(bottom_p)
	_hinges["bottom"] = bottom_h


func _create_face_panel(key: String) -> Node3D:
	var holder := Node3D.new()
	var fine_tex := UWPalette.get_fine_noise()
	var coarse_tex := UWPalette.get_coarse_noise()
	var face_seed := Vector2(float(hash("lab_" + key) % 997) / 97.0, float(hash(key) % 991) / 89.0)

	var front := MeshInstance3D.new()
	var fq := QuadMesh.new()
	fq.size = Vector2(0.94, 0.94)
	front.mesh = fq
	front.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	var smat := ShaderMaterial.new()
	smat.shader = FACE_SHADER
	smat.set_shader_parameter("fine_noise", fine_tex)
	smat.set_shader_parameter("seed", face_seed)
	smat.set_shader_parameter("blind_mix", 0.0)
	front.material_override = smat
	holder.add_child(front)
	_face_mats[key] = smat

	var back := MeshInstance3D.new()
	var bq := QuadMesh.new()
	bq.size = Vector2(0.94, 0.94)
	back.mesh = bq
	back.position = Vector3(0.0, -0.004, 0.0)
	back.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = UWPalette.INK_PRIMARY
	bmat.roughness = 1.0
	back.material_override = bmat
	holder.add_child(back)

	var icon := MeshInstance3D.new()
	var iq := QuadMesh.new()
	iq.size = Vector2(0.62, 0.62)
	icon.mesh = iq
	icon.position = Vector3(0.0, 0.004, 0.0)
	icon.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	var imat := ShaderMaterial.new()
	imat.shader = WORN_DECAL
	imat.set_shader_parameter("fine_noise", fine_tex)
	imat.set_shader_parameter("coarse_noise", coarse_tex)
	imat.set_shader_parameter("tint", UWPalette.INK_PRIMARY)
	imat.set_shader_parameter("opacity", 1.0)
	imat.set_shader_parameter("seed", face_seed + Vector2(0.3, 0.7))
	icon.material_override = imat
	holder.add_child(icon)
	_icon_mats[key] = imat

	var ring := MeshInstance3D.new()
	var rq := QuadMesh.new()
	rq.size = Vector2(0.22, 0.10)
	ring.mesh = rq
	ring.position = Vector3(0.0, 0.006, -0.37)
	ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	ring.material_override = _anchor_mat
	ring.visible = false
	holder.add_child(ring)
	_anchor_rings[key] = ring

	return holder


func set_fold(v: float) -> void:
	if _fold_tw != null and _fold_tw.is_valid():
		_fold_tw.kill()
	_apply_fold(clampf(v, 0.0, 1.0))
	if _slider != null:
		_slider.set_value_no_signal(fold_amount)


func _apply_fold(v: float) -> void:
	fold_amount = clampf(v, 0.0, 1.0)
	if _hinges.is_empty():
		return
	var a := PI * 0.5 * fold_amount
	(_hinges["north"] as Node3D).rotation.x = -a
	(_hinges["south"] as Node3D).rotation.x = a
	(_hinges["east"] as Node3D).rotation.z = -a
	(_hinges["west"] as Node3D).rotation.z = a
	(_hinges["bottom"] as Node3D).rotation.x = a
	_net_root.position = Vector3(0.0, 0.5 * fold_amount, -0.45 * (1.0 - fold_amount))
	if _fold_btn != null:
		_fold_btn.text = tr("Unfold (F)") if fold_amount >= 0.5 else tr("Fold (F)")


func toggle_fold() -> void:
	var target := 0.0 if fold_amount >= 0.5 else 1.0
	if reduced_motion or not is_inside_tree():
		set_fold(target)
		return
	if _fold_tw != null and _fold_tw.is_valid():
		_fold_tw.kill()
	_fold_tw = create_tween()
	_fold_tw.tween_method(
		func(val: float) -> void:
			_apply_fold(val)
			if _slider != null:
				_slider.set_value_no_signal(val),
		fold_amount,
		target,
		0.55
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func set_net_context(
	dice_list: Array,
	active_idx: int,
	team_idx: int,
	distinct_nets: int,
	op_formula: String,
	is_peek: bool
) -> void:
	_dice_list = dice_list
	_active_idx = clampi(active_idx, 0, maxi(0, dice_list.size() - 1))
	_team_idx = team_idx
	_distinct_nets = distinct_nets
	_is_peek = is_peek

	if _anchor_mat != null:
		_anchor_mat.albedo_color = UWPalette.team_ink(team_idx)
	_title_lbl.text = tr("Peek net") if is_peek else tr("Cube net")
	if is_peek:
		_share_lbl.text = ""
	elif distinct_nets <= 1:
		_share_lbl.text = tr("Shared net")
	elif distinct_nets == 2:
		_share_lbl.text = tr("2 nets")
	else:
		_share_lbl.text = tr("3 nets")

	_op_lbl.text = op_formula
	_op_lbl.visible = op_formula != ""
	_anchor_lbl.text = tr("Anchor")
	if _fold_btn != null:
		_fold_btn.text = tr("Unfold (F)") if fold_amount >= 0.5 else tr("Fold (F)")
	_refresh_faces()


func _refresh_faces() -> void:
	for i in range(_cube_btns.size()):
		var b := _cube_btns[i]
		b.visible = not _is_peek
		_paint_chip(b, i == _active_idx)
	for key in _anchor_btns.keys():
		_paint_chip(_anchor_btns[key] as Button, bool(_anchored_faces.get(key, false)))

	if _dice_list.is_empty() or _active_idx >= _dice_list.size():
		return
	var die: DiceState = _dice_list[_active_idx]
	var map := {
		"top": die.top,
		"bottom": die.bottom,
		"north": die.north,
		"south": die.south,
		"east": die.east,
		"west": die.west,
	}
	for key in FACE_KEYS:
		var sym: int = map[key]
		(_face_mats[key] as ShaderMaterial).set_shader_parameter("face_color", UWPalette.face_pencil(sym))
		(_face_mats[key] as ShaderMaterial).set_shader_parameter("pattern", UWPalette.face_pattern(sym))
		(_icon_mats[key] as ShaderMaterial).set_shader_parameter("icon_tex", _rps_textures[sym])


func _toggle_anchor(key: String) -> void:
	var next := not bool(_anchored_faces.get(key, false))
	_anchored_faces[key] = next
	if _anchor_rings.has(key):
		(_anchor_rings[key] as MeshInstance3D).visible = next
	if _anchor_btns.has(key):
		_paint_chip(_anchor_btns[key] as Button, next)


func _on_viewport_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging:
		_orbit_yaw.rotation_degrees.y -= event.relative.x * 0.55
		_orbit_pitch.rotation_degrees.x = clampf(_orbit_pitch.rotation_degrees.x - event.relative.y * 0.45, -82.0, -8.0)
