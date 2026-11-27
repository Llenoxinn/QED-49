class_name Arena3D
extends Node3D

signal cell_clicked(grid_pos: Vector2i)
signal cube_clicked(player_idx: int, die_idx: int)

const CELL_STEP := 1.08
const SLAB_SIZE := 0.99
const SLAB_HEIGHT := 0.16
const ICON_QUAD_SIZE := 0.60

var _camera: Camera3D
var _slabs_root: Node3D
var _fleet_root: Node3D
var _path_markers_root: Node3D

var _slab_top_mats: Array[StandardMaterial3D] = []
var _slab_rim_mats: Array[StandardMaterial3D] = []
var _slab_icon_mats: Array[StandardMaterial3D] = []
var _challenge_badges: Dictionary = {} # Vector2i -> MeshInstance3D
var _challenge_mats: Dictionary = {} # Vector2i -> StandardMaterial3D
var _waypoint_labels: Array[Label3D] = []

var _fleet_rigs: Array = [[], []] # [player][die_idx] -> CubeRig3D
var _rps_textures: Dictionary = {}


func _ready() -> void:
	_rps_textures = {
		DiceState.Symbol.ROCK: load("res://assets/icons/rps_rock.svg"),
		DiceState.Symbol.PAPER: load("res://assets/icons/rps_paper.svg"),
		DiceState.Symbol.SCISSORS: load("res://assets/icons/rps_scissors.svg"),
	}
	_setup_studio_environment()
	_build_monolith_grid()
	_build_fleet_rigs()


func grid_to_world(gp: Vector2i) -> Vector3:
	return Vector3((gp.x - 3) * CELL_STEP, 0.0, (gp.y - 3) * CELL_STEP)


func _setup_studio_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#E2E5EC")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#F1F4F8")
	env.ambient_light_energy = 0.50
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58.0, -24.0, 0.0)
	sun.light_energy = 0.44
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30.0
	add_child(sun)

	# Unshaded architectural concrete studio floor so #E2E5EC never blows out to white
	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(46.0, 38.0)
	floor_mesh.mesh = pm
	floor_mesh.position = Vector3(0.0, -SLAB_HEIGHT - 0.02, 0.0)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color("#E2E5EC")
	floor_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	floor_mesh.material_override = floor_mat
	add_child(floor_mesh)

	# Recessed dark plinth framing the 7x7 monolith stage
	var plinth := MeshInstance3D.new()
	var pbox := BoxMesh.new()
	var total_span := BoardState.SIZE * CELL_STEP + 0.24
	pbox.size = Vector3(total_span, 0.05, total_span)
	plinth.mesh = pbox
	plinth.position = Vector3(0.0, -SLAB_HEIGHT - 0.005, 0.0)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color("#07090D")
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plinth.material_override = pmat
	add_child(plinth)

	# Pitched 3D Perspective Studio Camera framed cleanly between Top Diagram & Bottom Bar
	_camera = Camera3D.new()
	_camera.name = "StudioCamera3D"
	_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	_camera.fov = 33.5
	_camera.position = Vector3(0.0, 11.55, 9.95)
	add_child(_camera)
	_camera.look_at(Vector3(0.0, -0.18, -0.22), Vector3.UP)


func _build_monolith_grid() -> void:
	_slabs_root = Node3D.new()
	_slabs_root.name = "SlabsRoot"
	add_child(_slabs_root)

	_path_markers_root = Node3D.new()
	_path_markers_root.name = "PathMarkersRoot"
	add_child(_path_markers_root)

	_slab_top_mats.clear()
	_slab_rim_mats.clear()
	_slab_icon_mats.clear()

	for r in range(BoardState.SIZE):
		for c in range(BoardState.SIZE):
			var gp := Vector2i(c, r)
			var wpos := grid_to_world(gp)

			var slab_holder := Node3D.new()
			slab_holder.position = wpos
			_slabs_root.add_child(slab_holder)

			# Outer beveled dark base/rim block
			var base_block := MeshInstance3D.new()
			var b_mesh := BoxMesh.new()
			b_mesh.size = Vector3(SLAB_SIZE, SLAB_HEIGHT, SLAB_SIZE)
			base_block.mesh = b_mesh
			base_block.position = Vector3(0.0, -SLAB_HEIGHT * 0.5, 0.0)
			var rim_mat := StandardMaterial3D.new()
			rim_mat.albedo_color = UWPalette.SLAB_RIM
			rim_mat.roughness = 0.78
			base_block.material_override = rim_mat
			slab_holder.add_child(base_block)
			_slab_rim_mats.append(rim_mat)

			# Matte obsidian inset top cap
			var top_cap := MeshInstance3D.new()
			var t_q := QuadMesh.new()
			t_q.size = Vector2(SLAB_SIZE - 0.05, SLAB_SIZE - 0.05)
			top_cap.mesh = t_q
			top_cap.position = Vector3(0.0, 0.002, 0.0)
			top_cap.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			var top_mat := StandardMaterial3D.new()
			top_mat.albedo_color = Color("#0F1219")
			top_mat.roughness = 0.96
			top_mat.metallic_specular = 0.08
			top_cap.material_override = top_mat
			slab_holder.add_child(top_cap)
			_slab_top_mats.append(top_mat)

			# Crisp white RPS silhouette decal
			var icon_decal := MeshInstance3D.new()
			var i_q := QuadMesh.new()
			i_q.size = Vector2(ICON_QUAD_SIZE, ICON_QUAD_SIZE)
			icon_decal.mesh = i_q
			icon_decal.position = Vector3(0.0, 0.005, 0.0)
			icon_decal.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			var icon_mat := StandardMaterial3D.new()
			icon_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			icon_mat.albedo_color = UWPalette.ICON_CHALK
			icon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			icon_decal.material_override = icon_mat
			slab_holder.add_child(icon_decal)
			_slab_icon_mats.append(icon_mat)

			# Gold Diamond (⋄) badge mesh (shown on Challenge Cells)
			var diamond := MeshInstance3D.new()
			var dq := QuadMesh.new()
			dq.size = Vector2(0.17, 0.17)
			diamond.mesh = dq
			diamond.position = Vector3(0.33, 0.007, -0.33)
			diamond.rotation_degrees = Vector3(-90.0, 45.0, 0.0)
			var dmat := StandardMaterial3D.new()
			dmat.albedo_color = UWPalette.CHALLENGE_GOLD
			dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			diamond.material_override = dmat
			diamond.visible = false
			slab_holder.add_child(diamond)
			_challenge_badges[gp] = diamond
			_challenge_mats[gp] = dmat


func _build_fleet_rigs() -> void:
	_fleet_root = Node3D.new()
	_fleet_root.name = "FleetRoot"
	add_child(_fleet_root)

	_fleet_rigs = [[], []]
	var prefixes := ["R", "B"]
	for p in range(2):
		for d in range(MatchState.FLEET_SIZE):
			var rig := CubeRig3D.new()
			var id_str := "%s%d" % [prefixes[p], d + 1]
			rig.name = "Cube_" + id_str
			_fleet_root.add_child(rig)
			rig.setup(p, d, id_str, Vector2i.ZERO, DiceState.new(), CELL_STEP, p == 0)
			_fleet_rigs[p].append(rig)


func rebuild_from_match(match_state: MatchState, p0_reveal: bool, p1_reveal: bool) -> void:
	for r in range(BoardState.SIZE):
		for c in range(BoardState.SIZE):
			var gp := Vector2i(c, r)
			var idx := r * BoardState.SIZE + c
			var sym := match_state.board.get_symbol(gp)
			_slab_icon_mats[idx].albedo_texture = _rps_textures[sym]

	for p in range(2):
		var rev := p0_reveal if p == 0 else p1_reveal
		for d in range(MatchState.FLEET_SIZE):
			var rig: CubeRig3D = _fleet_rigs[p][d]
			rig.sync_from_match(match_state.dice_positions[p][d], match_state.dice_states[p][d], rev)

	refresh_board_overlays(match_state, p0_reveal, p1_reveal)


func refresh_board_overlays(match_state: MatchState, p0_reveal: bool, p1_reveal: bool) -> void:
	# Update cube selection & face visibility
	for p in range(2):
		var rev := p0_reveal if p == 0 else p1_reveal
		for d in range(MatchState.FLEET_SIZE):
			var rig: CubeRig3D = _fleet_rigs[p][d]
			var show_this_cube := rev or (
				p == match_state.active_player and match_state.peek_active_for_die == d
			)
			rig.set_reveal_mode(show_this_cube)
			var sel := (
				match_state.phase == MatchState.Phase.SELECT_AND_PATH
				and p == match_state.active_player
				and d == match_state.selected_die_idx
			)
			rig.set_selected(sel)

	# Compute queued path cells & legal next adjacent cells
	var path_cells: Array[Vector2i] = []
	var legal_cells: Array[Vector2i] = []

	if match_state.phase == MatchState.Phase.SELECT_AND_PATH:
		var start_p: Vector2i = match_state.dice_positions[match_state.active_player][match_state.selected_die_idx]
		var head := start_p
		for step_d in match_state.queued_dirs:
			head += step_d
			path_cells.append(head)
		var occ := match_state.get_other_occupied_positions(match_state.active_player, match_state.selected_die_idx)
		for next_d in PathValidator.get_legal_next_dirs(start_p, match_state.queued_dirs, match_state.required_steps, occ):
			legal_cells.append(head + next_d)

	for r in range(BoardState.SIZE):
		for c in range(BoardState.SIZE):
			var gp := Vector2i(c, r)
			var idx := r * BoardState.SIZE + c
			var is_chal := match_state.board.is_challenge_cell(gp)
			var is_charged := match_state.board.is_challenge_charged(gp)

			var badge: MeshInstance3D = _challenge_badges[gp]
			var bmat: StandardMaterial3D = _challenge_mats[gp]
			badge.visible = is_chal
			if is_chal:
				bmat.albedo_color = UWPalette.CHALLENGE_GOLD if is_charged else UWPalette.CHALLENGE_GOLD_DIM

			if path_cells.has(gp):
				_slab_top_mats[idx].albedo_color = UWPalette.PATH_SLAB_FILL
				_slab_rim_mats[idx].albedo_color = UWPalette.PATH_ROSE
			elif legal_cells.has(gp):
				_slab_top_mats[idx].albedo_color = UWPalette.LEGAL_SLAB_FILL
				_slab_rim_mats[idx].albedo_color = UWPalette.LEGAL_MINT
			else:
				_slab_top_mats[idx].albedo_color = UWPalette.SLAB_TOP
				_slab_rim_mats[idx].albedo_color = (
					UWPalette.CHALLENGE_GOLD if is_charged else UWPalette.SLAB_RIM
				)

	_rebuild_waypoint_markers(path_cells)


func _rebuild_waypoint_markers(path_cells: Array[Vector2i]) -> void:
	for lbl in _waypoint_labels:
		lbl.queue_free()
	_waypoint_labels.clear()

	for i in range(path_cells.size()):
		var gp := path_cells[i]
		var wpos := grid_to_world(gp)
		var lbl := Label3D.new()
		lbl.text = str(i + 1)
		lbl.position = Vector3(wpos.x - 0.32, 0.015, wpos.z - 0.30)
		lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		lbl.pixel_size = 0.0046
		lbl.font_size = 44
		lbl.outline_size = 8
		lbl.modulate = UWPalette.PATH_ROSE
		lbl.outline_modulate = UWPalette.INK_PRIMARY
		_path_markers_root.add_child(lbl)
		_waypoint_labels.append(lbl)


func animate_move(player_idx: int, die_idx: int, dirs: Array[Vector2i]) -> void:
	var rig: CubeRig3D = _fleet_rigs[player_idx][die_idx]
	await rig.animate_roll_path(dirs)


func animate_pivot(player_idx: int, die_idx: int, dir: Vector2i) -> void:
	var rig: CubeRig3D = _fleet_rigs[player_idx][die_idx]
	await rig.animate_in_place_pivot(dir)


func flash_landing_slab(gp: Vector2i, delta: int) -> void:
	if gp.x < 0 or gp.x >= BoardState.SIZE or gp.y < 0 or gp.y >= BoardState.SIZE:
		return
	var idx := gp.y * BoardState.SIZE + gp.x
	var flash_col := UWPalette.SLAB_RIM
	if delta > 0:
		flash_col = UWPalette.LEGAL_MINT
	elif delta < 0:
		flash_col = UWPalette.FLEET_CRIMSON
	else:
		flash_col = UWPalette.PAPER_WHITE

	_slab_rim_mats[idx].albedo_color = flash_col
	var tw := create_tween()
	tw.tween_property(_slab_rim_mats[idx], "albedo_color", UWPalette.SLAB_RIM, 0.55)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_handle_screen_click(event.position)


func _handle_screen_click(screen_pos: Vector2) -> void:
	if _camera == null:
		return
	var ray_origin := _camera.project_ray_origin(screen_pos)
	var ray_dir := _camera.project_ray_normal(screen_pos)

	# 1. Check direct 3D AABB hit on standing fleet cubes (closest hit wins)
	var best_dist := INF
	var hit_p := -1
	var hit_d := -1
	var half := CubeRig3D.HALF_SIZE
	for p in range(2):
		for d in range(MatchState.FLEET_SIZE):
			var rig: CubeRig3D = _fleet_rigs[p][d]
			var box := AABB(
				rig.position + Vector3(-half, 0.0, -half),
				Vector3(CubeRig3D.CUBE_SIZE, CubeRig3D.CUBE_SIZE, CubeRig3D.CUBE_SIZE)
			)
			var hit = box.intersects_ray(ray_origin, ray_dir)
			if hit != null:
				var dist := ray_origin.distance_to(hit)
				if dist < best_dist:
					best_dist = dist
					hit_p = p
					hit_d = d

	if hit_p != -1:
		cube_clicked.emit(hit_p, hit_d)
		return

	# 2. Intersect ground slab plane y = 0.0
	var ground := Plane(Vector3.UP, 0.0)
	var g_hit = ground.intersects_ray(ray_origin, ray_dir)
	if g_hit == null:
		return
	var col := roundi(g_hit.x / CELL_STEP + 3.0)
	var row := roundi(g_hit.z / CELL_STEP + 3.0)
	if col >= 0 and col < BoardState.SIZE and row >= 0 and row < BoardState.SIZE:
		cell_clicked.emit(Vector2i(col, row))
