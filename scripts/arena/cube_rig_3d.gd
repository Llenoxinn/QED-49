class_name CubeRig3D
extends Node3D

signal step_landed(grid_pos: Vector2i, step_index: int, is_final: bool)

const CUBE_SIZE := 0.88
const HALF_SIZE := CUBE_SIZE * 0.5
const FACE_PANEL_SIZE := 0.81
const ICON_PANEL_SIZE := 0.56
const ROLL_STEP_SECONDS := 0.16
const WORN_DECAL := preload("res://assets/shaders/worn_decal.gdshader")

var player_idx: int = 0
var die_idx: int = 0
var unit_label_text: String = "R1"
var grid_pos: Vector2i = Vector2i.ZERO
var cell_step: float = 1.09

var visual_state: DiceState = DiceState.new()
var reveal_faces: bool = true
var is_selected: bool = false
var reduced_motion: bool = false

var _edge_pivot: Node3D
var _cube_body: Node3D
var _core_mesh: MeshInstance3D
var _core_mat: StandardMaterial3D
var _select_brackets: Node3D
var _pip_nodes: Array[MeshInstance3D] = []
var _pip_mat: StandardMaterial3D
var _bracket_mat: StandardMaterial3D

var _face_mats: Dictionary = {} # key -> ShaderMaterial
var _icon_mats: Dictionary = {} # key -> ShaderMaterial
var _icon_meshes: Dictionary = {} # key -> MeshInstance3D
var _rps_textures: Dictionary = {}
var _face_shader: Shader
var _is_rolling: bool = false
var _hop_tw: Tween
var _pulse_time: float = 0.0
var _blind_sweep_active: bool = false
var _sweep_target_reveal: bool = true
var _sweep_tw: Tween


func _ready() -> void:
	_rps_textures = {
		DiceState.Symbol.ROCK: load("res://assets/icons/rps_rock.svg"),
		DiceState.Symbol.PAPER: load("res://assets/icons/rps_paper.svg"),
		DiceState.Symbol.SCISSORS: load("res://assets/icons/rps_scissors.svg"),
	}
	_face_shader = load("res://assets/shaders/plaster_cube_face.gdshader")
	_build_rig()
	_refresh_visuals()


func setup(
	p_player: int,
	p_die_idx: int,
	p_id_text: String,
	p_grid_pos: Vector2i,
	p_state: DiceState,
	p_cell_step: float,
	p_reveal: bool
) -> void:
	player_idx = p_player
	die_idx = p_die_idx
	unit_label_text = p_id_text
	grid_pos = p_grid_pos
	visual_state = p_state.clone()
	cell_step = p_cell_step
	reveal_faces = p_reveal
	position = grid_to_world(grid_pos)
	if is_node_ready():
		_refresh_visuals()


func grid_to_world(gp: Vector2i) -> Vector3:
	return Vector3((gp.x - 3) * cell_step, 0.0, (gp.y - 3) * cell_step)


func _build_rig() -> void:
	# Soft radial contact ambient-occlusion shadow grounded on the slab
	var ao_quad := MeshInstance3D.new()
	var ao_mesh := QuadMesh.new()
	ao_mesh.size = Vector2(1.18, 1.18)
	ao_quad.mesh = ao_mesh
	ao_quad.position = Vector3(0.02, 0.004, 0.03)
	ao_quad.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	var ao_mat := StandardMaterial3D.new()
	ao_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ao_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ao_mat.albedo_texture = load("res://assets/icons/contact_shadow.svg")
	ao_quad.material_override = ao_mat
	add_child(ao_quad)

	_edge_pivot = Node3D.new()
	_edge_pivot.name = "EdgePivot"
	add_child(_edge_pivot)

	_cube_body = Node3D.new()
	_cube_body.name = "CubeBody"
	_cube_body.position = Vector3(0.0, HALF_SIZE, 0.0)
	_edge_pivot.add_child(_cube_body)

	# Matte dark anodized chassis creating crisp physical seams around all 6 faces
	_core_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(CUBE_SIZE, CUBE_SIZE, CUBE_SIZE)
	_core_mesh.mesh = box
	_core_mat = StandardMaterial3D.new()
	# Graphite body: the gaps between face panels read as the cube's inked outline.
	_core_mat.albedo_color = UWPalette.INK_PRIMARY
	_core_mat.roughness = 1.0
	_core_mesh.material_override = _core_mat
	_cube_body.add_child(_core_mesh)

	var face_defs := {
		"top":    {"pos": Vector3(0.0, HALF_SIZE + 0.002, 0.0),  "rot": Vector3(-90.0, 0.0, 0.0)},
		"bottom": {"pos": Vector3(0.0, -HALF_SIZE - 0.002, 0.0), "rot": Vector3(90.0, 0.0, 0.0)},
		"south":  {"pos": Vector3(0.0, 0.0, HALF_SIZE + 0.002),  "rot": Vector3(0.0, 0.0, 0.0)},
		"north":  {"pos": Vector3(0.0, 0.0, -HALF_SIZE - 0.002), "rot": Vector3(0.0, 180.0, 0.0)},
		"east":   {"pos": Vector3(HALF_SIZE + 0.002, 0.0, 0.0),  "rot": Vector3(0.0, 90.0, 0.0)},
		"west":   {"pos": Vector3(-HALF_SIZE - 0.002, 0.0, 0.0), "rot": Vector3(0.0, -90.0, 0.0)},
	}

	var fine_tex := UWPalette.get_fine_noise()
	for key in face_defs.keys():
		var def: Dictionary = face_defs[key]
		var panel := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(FACE_PANEL_SIZE, FACE_PANEL_SIZE)
		panel.mesh = q
		panel.position = def["pos"]
		panel.rotation_degrees = def["rot"]

		var smat := ShaderMaterial.new()
		smat.shader = _face_shader
		smat.set_shader_parameter("fine_noise", fine_tex)
		# Seed from name+face (name is set before add_child) so every face wears differently.
		var face_seed := Vector2(float(hash(String(name) + key) % 997) / 97.0, float(hash(key) % 991) / 89.0)
		smat.set_shader_parameter("seed", face_seed)
		panel.material_override = smat
		_cube_body.add_child(panel)
		_face_mats[key] = smat

		var icon_mesh := MeshInstance3D.new()
		var iq := QuadMesh.new()
		iq.size = Vector2(ICON_PANEL_SIZE, ICON_PANEL_SIZE)
		icon_mesh.mesh = iq
		icon_mesh.position = Vector3(0.0, 0.0, 0.003)
		var imat := ShaderMaterial.new()
		imat.shader = WORN_DECAL
		imat.set_shader_parameter("fine_noise", fine_tex)
		imat.set_shader_parameter("coarse_noise", UWPalette.get_coarse_noise())
		imat.set_shader_parameter("tint", UWPalette.INK_PRIMARY)
		imat.set_shader_parameter("seed", face_seed + Vector2(0.5, 0.25))
		icon_mesh.material_override = imat
		panel.add_child(icon_mesh)
		_icon_mats[key] = imat
		_icon_meshes[key] = icon_mesh

	# Minimalist tactile unit pips (•, ••, •••) inlaid near top-back edge — zero ugly Label3D text!
	_pip_nodes.clear()
	_pip_mat = StandardMaterial3D.new()
	_pip_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var pip_mat := _pip_mat
	for i in range(3):
		var pip := MeshInstance3D.new()
		var pq := QuadMesh.new()
		pq.size = Vector2(0.065, 0.065)
		pip.mesh = pq
		pip.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		pip.material_override = pip_mat
		_cube_body.add_child(pip)
		_pip_nodes.append(pip)

	# Precision 4-corner white broadcast reticle on the slab around the selected cube
	_select_brackets = Node3D.new()
	_bracket_mat = StandardMaterial3D.new()
	_bracket_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var b_mat := _bracket_mat
	var offsets := [
		Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)
	]
	for off in offsets:
		var bar_a := MeshInstance3D.new()
		var qa := QuadMesh.new()
		qa.size = Vector2(0.20, 0.045)
		bar_a.mesh = qa
		bar_a.position = Vector3(off.x * 0.39, 0.009, off.y * 0.47)
		bar_a.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		bar_a.material_override = b_mat
		_select_brackets.add_child(bar_a)

		var bar_b := MeshInstance3D.new()
		var qb := QuadMesh.new()
		qb.size = Vector2(0.045, 0.20)
		bar_b.mesh = qb
		bar_b.position = Vector3(off.x * 0.47, 0.009, off.y * 0.39)
		bar_b.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		bar_b.material_override = b_mat
		_select_brackets.add_child(bar_b)

	_select_brackets.visible = false
	add_child(_select_brackets)


func set_selected(sel: bool) -> void:
	var became_selected := sel and not is_selected
	is_selected = sel
	if is_node_ready():
		_select_brackets.visible = sel and not _is_rolling
		if not sel:
			_pulse_time = 0.0
			_select_brackets.scale = Vector3.ONE
		elif became_selected and not reduced_motion and not _is_rolling:
			_play_selection_hop()


func _play_selection_hop() -> void:
	if _hop_tw != null and _hop_tw.is_valid():
		_hop_tw.kill()
	_cube_body.position.y = HALF_SIZE
	_hop_tw = create_tween()
	_hop_tw.tween_property(_cube_body, "position:y", HALF_SIZE + 0.085, 0.065).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hop_tw.tween_property(_cube_body, "position:y", HALF_SIZE, 0.085).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _process(delta: float) -> void:
	if is_selected and _select_brackets != null and _select_brackets.visible and not reduced_motion:
		_pulse_time += delta * 4.5
		var s := 1.0175 + 0.0175 * sin(_pulse_time)
		_select_brackets.scale = Vector3(s, 1.0, s)
	elif _select_brackets != null and _select_brackets.scale != Vector3.ONE:
		_select_brackets.scale = Vector3.ONE
		_pulse_time = 0.0


func set_reveal_mode(reveal: bool) -> void:
	if _blind_sweep_active and reveal == _sweep_target_reveal:
		reveal_faces = reveal
		return
	if _sweep_tw != null and _sweep_tw.is_valid():
		_sweep_tw.kill()
	_blind_sweep_active = false
	reveal_faces = reveal
	if is_node_ready():
		_refresh_visuals()


func sync_from_match(new_pos: Vector2i, new_state: DiceState, reveal: bool) -> void:
	_is_rolling = false
	if _sweep_tw != null and _sweep_tw.is_valid():
		_sweep_tw.kill()
	_blind_sweep_active = false
	grid_pos = new_pos
	visual_state = new_state.clone()
	reveal_faces = reveal
	_reset_pivot_transform()
	position = grid_to_world(grid_pos)
	if is_node_ready():
		_refresh_visuals()


func _reset_pivot_transform() -> void:
	if _hop_tw != null and _hop_tw.is_valid():
		_hop_tw.kill()
	if _edge_pivot != null:
		_edge_pivot.position = Vector3.ZERO
		_edge_pivot.rotation = Vector3.ZERO
	if _cube_body != null:
		_cube_body.position = Vector3(0.0, HALF_SIZE, 0.0)
		_cube_body.rotation = Vector3.ZERO
		_cube_body.scale = Vector3.ONE


func _refresh_visuals() -> void:
	var map := {
		"top": visual_state.top,
		"bottom": visual_state.bottom,
		"north": visual_state.north,
		"south": visual_state.south,
		"east": visual_state.east,
		"west": visual_state.west,
	}

	for key in map.keys():
		var sym: int = map[key]
		var smat: ShaderMaterial = _face_mats[key]
		var imat: ShaderMaterial = _icon_mats[key]
		var imesh: MeshInstance3D = _icon_meshes[key]
		smat.set_shader_parameter("face_color", UWPalette.face_pencil(sym))
		smat.set_shader_parameter("pattern", UWPalette.face_pattern(sym))
		smat.set_shader_parameter("blind_ink", UWPalette.team_ink(player_idx))
		smat.set_shader_parameter("blind_mix", 0.0 if reveal_faces else 1.0)
		imat.set_shader_parameter("icon_tex", _rps_textures[sym])
		imat.set_shader_parameter("opacity", 1.0 if reveal_faces else 0.0)
		imesh.visible = reveal_faces

	# Pips are graphite on plaster, paper-white on a blind (inked) top face.
	_pip_mat.albedo_color = UWPalette.INK_PRIMARY if reveal_faces else UWPalette.PAPER_WHITE
	# Selection brackets are chalked on the slate in the team's colour (white chalk = legal steps).
	_bracket_mat.albedo_color = UWPalette.team_chalk(player_idx)

	# Position subtle unit index pips (1, 2, or 3 dots) cleanly along the top-north rim
	var count := die_idx + 1
	var spacing := 0.11
	var start_x := -0.5 * float(count - 1) * spacing
	var y_pos := HALF_SIZE + 0.006
	var z_pos := -0.31 if reveal_faces else 0.0
	for i in range(3):
		var pip := _pip_nodes[i]
		pip.visible = i < count
		if i < count:
			pip.position = Vector3(start_x + float(i) * spacing, y_pos, z_pos)

	_select_brackets.visible = is_selected


func play_blind_sweep(to_blind: bool, delay: float = 0.0) -> void:
	var target_reveal := not to_blind
	if _sweep_tw != null and _sweep_tw.is_valid():
		_sweep_tw.kill()
	if reduced_motion or not is_node_ready():
		_blind_sweep_active = false
		reveal_faces = target_reveal
		if is_node_ready():
			_refresh_visuals()
		return

	_blind_sweep_active = true
	_sweep_target_reveal = target_reveal
	reveal_faces = target_reveal
	var from_mix := 0.0 if to_blind else 1.0
	var to_mix := 1.0 if to_blind else 0.0
	_refresh_visuals()
	_apply_blind_progress(from_mix)

	_sweep_tw = create_tween()
	if delay > 0.0:
		_sweep_tw.tween_interval(delay)
	_sweep_tw.tween_callback(func() -> void:
		if not _is_rolling and is_inside_tree():
			_play_sweep_hop()
	)
	_sweep_tw.tween_method(_apply_blind_progress, from_mix, to_mix, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_sweep_tw.tween_callback(func() -> void:
		_blind_sweep_active = false
		if is_inside_tree():
			_refresh_visuals()
	)


func _apply_blind_progress(mix_val: float) -> void:
	var icon_alpha := 1.0 - mix_val
	for key in _face_mats.keys():
		(_face_mats[key] as ShaderMaterial).set_shader_parameter("blind_mix", mix_val)
		(_icon_mats[key] as ShaderMaterial).set_shader_parameter("opacity", icon_alpha)
		(_icon_meshes[key] as MeshInstance3D).visible = icon_alpha > 0.01


func _play_sweep_hop() -> void:
	if _hop_tw != null and _hop_tw.is_valid():
		_hop_tw.kill()
	_cube_body.position.y = HALF_SIZE
	_hop_tw = create_tween()
	_hop_tw.tween_property(_cube_body, "position:y", HALF_SIZE + 0.09, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hop_tw.tween_property(_cube_body, "position:y", HALF_SIZE, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func animate_roll_path(dirs: Array[Vector2i]) -> void:
	_is_rolling = true
	if _hop_tw != null and _hop_tw.is_valid():
		_hop_tw.kill()
	_select_brackets.visible = false
	for i in range(dirs.size()):
		await animate_single_step(dirs[i], i, i == dirs.size() - 1)
		if not is_inside_tree():
			return
	_is_rolling = false
	_select_brackets.visible = is_selected


func animate_single_step(dir: Vector2i, step_index: int = 0, is_final: bool = true) -> void:
	var pivot_offset := Vector3(dir.x * HALF_SIZE, 0.0, dir.y * HALF_SIZE)
	_edge_pivot.position = pivot_offset
	_cube_body.position = Vector3(-dir.x * HALF_SIZE, HALF_SIZE, -dir.y * HALF_SIZE)

	var target_rot := Vector3.ZERO
	if dir == DiceState.DIR_SOUTH:
		target_rot.x = PI * 0.5
	elif dir == DiceState.DIR_NORTH:
		target_rot.x = -PI * 0.5
	elif dir == DiceState.DIR_EAST:
		target_rot.z = -PI * 0.5
	elif dir == DiceState.DIR_WEST:
		target_rot.z = PI * 0.5

	var next_grid := grid_pos + dir
	var slide_delta := Vector3(dir.x * (cell_step - CUBE_SIZE), 0.0, dir.y * (cell_step - CUBE_SIZE))
	var start_world := position

	if reduced_motion:
		var tw_rm := create_tween().set_parallel(true)
		tw_rm.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw_rm.tween_property(_edge_pivot, "rotation", target_rot, 0.11)
		tw_rm.tween_property(self, "position", start_world + slide_delta, 0.11)
		await tw_rm.finished
	else:
		var tw1 := create_tween().set_parallel(true)
		tw1.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw1.tween_property(_edge_pivot, "rotation", target_rot * 0.55, 0.095)
		tw1.tween_property(self, "position", start_world + slide_delta * 0.45, 0.095)
		await tw1.finished
		if not is_inside_tree():
			return

		var tw2 := create_tween().set_parallel(true)
		tw2.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw2.tween_property(_edge_pivot, "rotation", target_rot, 0.070)
		tw2.tween_property(self, "position", start_world + slide_delta, 0.070)
		await tw2.finished

	if not is_inside_tree():
		return

	grid_pos = next_grid
	visual_state.roll_in_place(dir)
	_reset_pivot_transform()
	position = grid_to_world(grid_pos)
	_refresh_visuals()
	step_landed.emit(grid_pos, step_index, is_final)

	if is_final and not reduced_motion:
		_cube_body.scale = Vector3(1.05, 0.93, 1.05)
		var settle := create_tween()
		settle.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		settle.tween_property(_cube_body, "scale", Vector3.ONE, 0.09)
		await settle.finished
		if not is_inside_tree():
			return


func animate_in_place_pivot(dir: Vector2i) -> void:
	_is_rolling = true
	var target_rot := Vector3.ZERO
	if dir == DiceState.DIR_SOUTH:
		target_rot.x = PI * 0.5
	elif dir == DiceState.DIR_NORTH:
		target_rot.x = -PI * 0.5
	elif dir == DiceState.DIR_EAST:
		target_rot.z = -PI * 0.5
	elif dir == DiceState.DIR_WEST:
		target_rot.z = PI * 0.5

	var tw := create_tween()
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_cube_body, "rotation", target_rot, 0.18)
	await tw.finished
	if not is_inside_tree():
		return

	_is_rolling = false
	visual_state.roll_in_place(dir)
	_reset_pivot_transform()
	_refresh_visuals()


func animate_landing_reveal(_delta: int) -> void:
	if not is_inside_tree() or not is_node_ready():
		return
	_is_rolling = true
	_select_brackets.visible = false
	if _hop_tw != null and _hop_tw.is_valid():
		_hop_tw.kill()

	var bsmat: ShaderMaterial = _face_mats["bottom"]
	var bimat: ShaderMaterial = _icon_mats["bottom"]
	var bimesh: MeshInstance3D = _icon_meshes["bottom"]
	bsmat.set_shader_parameter("blind_mix", 0.0)
	bimat.set_shader_parameter("opacity", 1.0)
	bimesh.visible = true

	if reduced_motion:
		var tw_rm := create_tween()
		tw_rm.tween_property(_cube_body, "position:y", HALF_SIZE + 0.12, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw_rm.tween_interval(0.15)
		tw_rm.tween_property(_cube_body, "position:y", HALF_SIZE, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await tw_rm.finished
	else:
		var tw_up := create_tween().set_parallel(true)
		tw_up.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw_up.tween_property(_cube_body, "position:y", HALF_SIZE + 0.46, 0.14)
		tw_up.tween_property(_cube_body, "rotation:x", deg_to_rad(-130.0), 0.14)
		await tw_up.finished
		if not is_inside_tree():
			return

		await get_tree().create_timer(0.34).timeout
		if not is_inside_tree():
			return

		var tw_down := create_tween().set_parallel(true)
		tw_down.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw_down.tween_property(_cube_body, "position:y", HALF_SIZE, 0.13)
		tw_down.tween_property(_cube_body, "rotation:x", 0.0, 0.13)
		await tw_down.finished

	if not is_inside_tree():
		return
	_is_rolling = false
	_reset_pivot_transform()
	_refresh_visuals()
