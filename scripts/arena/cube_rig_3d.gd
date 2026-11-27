class_name CubeRig3D
extends Node3D

const CUBE_SIZE := 0.88
const HALF_SIZE := CUBE_SIZE * 0.5
const FACE_PANEL_SIZE := 0.80
const ICON_PANEL_SIZE := 0.54
const ROLL_STEP_SECONDS := 0.16

var player_idx: int = 0
var die_idx: int = 0
var unit_label_text: String = "R1"
var grid_pos: Vector2i = Vector2i.ZERO
var cell_step: float = 1.08

var visual_state: DiceState = DiceState.new()
var reveal_faces: bool = true
var is_selected: bool = false

var _edge_pivot: Node3D
var _cube_body: Node3D
var _core_mesh: MeshInstance3D
var _core_mat: StandardMaterial3D
var _select_ring: MeshInstance3D
var _unit_label_3d: Label3D

var _face_mats: Dictionary = {} # key -> StandardMaterial3D
var _icon_mats: Dictionary = {} # key -> StandardMaterial3D
var _icon_meshes: Dictionary = {} # key -> MeshInstance3D
var _rps_textures: Dictionary = {}


func _ready() -> void:
	_rps_textures = {
		DiceState.Symbol.ROCK: load("res://assets/icons/rps_rock.svg"),
		DiceState.Symbol.PAPER: load("res://assets/icons/rps_paper.svg"),
		DiceState.Symbol.SCISSORS: load("res://assets/icons/rps_scissors.svg"),
	}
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
	_edge_pivot = Node3D.new()
	_edge_pivot.name = "EdgePivot"
	add_child(_edge_pivot)

	_cube_body = Node3D.new()
	_cube_body.name = "CubeBody"
	_cube_body.position = Vector3(0.0, HALF_SIZE, 0.0)
	_edge_pivot.add_child(_cube_body)

	# Structural dark seam body
	_core_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(CUBE_SIZE, CUBE_SIZE, CUBE_SIZE)
	_core_mesh.mesh = box
	_core_mat = StandardMaterial3D.new()
	_core_mat.albedo_color = UWPalette.INK_PRIMARY
	_core_mat.roughness = 0.85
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

	for key in face_defs.keys():
		var def: Dictionary = face_defs[key]
		var panel := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(FACE_PANEL_SIZE, FACE_PANEL_SIZE)
		panel.mesh = q
		panel.position = def["pos"]
		panel.rotation_degrees = def["rot"]

		var fmat := StandardMaterial3D.new()
		fmat.roughness = 0.65
		panel.material_override = fmat
		_cube_body.add_child(panel)
		_face_mats[key] = fmat

		var icon_mesh := MeshInstance3D.new()
		var iq := QuadMesh.new()
		iq.size = Vector2(ICON_PANEL_SIZE, ICON_PANEL_SIZE)
		icon_mesh.mesh = iq
		icon_mesh.position = Vector3(0.0, 0.0, 0.003)
		var imat := StandardMaterial3D.new()
		imat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		imat.albedo_color = UWPalette.INK_PRIMARY
		imat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		icon_mesh.material_override = imat
		panel.add_child(icon_mesh)
		_icon_mats[key] = imat
		_icon_meshes[key] = icon_mesh

	# Crisp unit identifier on top face (always crisp in Blind Mode; subtle corner tag in Reveal Mode)
	_unit_label_3d = Label3D.new()
	_unit_label_3d.position = Vector3(0.0, HALF_SIZE + 0.012, 0.0)
	_unit_label_3d.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_unit_label_3d.pixel_size = 0.0055
	_unit_label_3d.font_size = 46
	_unit_label_3d.outline_size = 8
	_unit_label_3d.modulate = UWPalette.PAPER_WHITE
	_unit_label_3d.outline_modulate = UWPalette.INK_PRIMARY
	_cube_body.add_child(_unit_label_3d)

	# Selection base ring on the slab around the active cube
	_select_ring = MeshInstance3D.new()
	var ring_q := QuadMesh.new()
	ring_q.size = Vector2(0.98, 0.98)
	_select_ring.mesh = ring_q
	_select_ring.position = Vector3(0.0, 0.008, 0.0)
	_select_ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 1.0, 1.0, 0.92)
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_select_ring.material_override = rmat
	_select_ring.visible = false
	add_child(_select_ring)


func set_selected(sel: bool) -> void:
	is_selected = sel
	if is_node_ready():
		_select_ring.visible = sel
		_core_mat.albedo_color = UWPalette.PAPER_WHITE if sel else UWPalette.INK_PRIMARY


func set_reveal_mode(reveal: bool) -> void:
	reveal_faces = reveal
	if is_node_ready():
		_refresh_visuals()


func sync_from_match(new_pos: Vector2i, new_state: DiceState, reveal: bool) -> void:
	grid_pos = new_pos
	visual_state = new_state.clone()
	reveal_faces = reveal
	_reset_pivot_transform()
	position = grid_to_world(grid_pos)
	if is_node_ready():
		_refresh_visuals()


func _reset_pivot_transform() -> void:
	if _edge_pivot != null:
		_edge_pivot.position = Vector3.ZERO
		_edge_pivot.rotation = Vector3.ZERO
	if _cube_body != null:
		_cube_body.position = Vector3(0.0, HALF_SIZE, 0.0)
		_cube_body.rotation = Vector3.ZERO


func _refresh_visuals() -> void:
	var map := {
		"top": visual_state.top,
		"bottom": visual_state.bottom,
		"north": visual_state.north,
		"south": visual_state.south,
		"east": visual_state.east,
		"west": visual_state.west,
	}
	var blind_fill := UWPalette.FLEET_CRIMSON if player_idx == 0 else UWPalette.FLEET_COBALT

	for key in map.keys():
		var sym: int = map[key]
		var fmat: StandardMaterial3D = _face_mats[key]
		var imat: StandardMaterial3D = _icon_mats[key]
		var imesh: MeshInstance3D = _icon_meshes[key]
		if reveal_faces:
			fmat.albedo_color = UWPalette.face_color(sym)
			imat.albedo_texture = _rps_textures[sym]
			imesh.visible = true
		else:
			fmat.albedo_color = blind_fill
			imesh.visible = false

	_unit_label_3d.text = unit_label_text
	if reveal_faces:
		_unit_label_3d.position = Vector3(-0.24, HALF_SIZE + 0.012, -0.24)
		_unit_label_3d.pixel_size = 0.0036
	else:
		_unit_label_3d.position = Vector3(0.0, HALF_SIZE + 0.012, 0.0)
		_unit_label_3d.pixel_size = 0.0058

	_select_ring.visible = is_selected
	_core_mat.albedo_color = UWPalette.PAPER_WHITE if is_selected else UWPalette.INK_PRIMARY


func animate_roll_path(dirs: Array[Vector2i]) -> void:
	_select_ring.visible = false
	for step_dir in dirs:
		await animate_single_step(step_dir)
	_select_ring.visible = is_selected


func animate_single_step(dir: Vector2i) -> void:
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

	var tw := create_tween().set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_edge_pivot, "rotation", target_rot, ROLL_STEP_SECONDS)
	tw.tween_property(self, "position", start_world + slide_delta, ROLL_STEP_SECONDS)
	await tw.finished

	grid_pos = next_grid
	visual_state.roll_in_place(dir)
	_reset_pivot_transform()
	position = grid_to_world(grid_pos)
	_refresh_visuals()


func animate_in_place_pivot(dir: Vector2i) -> void:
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

	visual_state.roll_in_place(dir)
	_reset_pivot_transform()
	_refresh_visuals()
