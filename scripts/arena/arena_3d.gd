class_name Arena3D
extends Node3D

signal cell_clicked(grid_pos: Vector2i)
signal cube_clicked(player_idx: int, die_idx: int)
signal cube_step_landed(player_idx: int, die_idx: int, grid_pos: Vector2i, step_index: int, is_final: bool)

const CELL_STEP := 1.09
const SLAB_SIZE := 0.97
const SLAB_HEIGHT := 0.15
const ICON_QUAD_SIZE := 0.62
const WORN_DECAL := preload("res://assets/shaders/worn_decal.gdshader")
const CAMERA_BASE_POS := Vector3(0.0, 11.45, 9.85)
const CAMERA_BASE_TARGET := Vector3(0.0, -0.18, -0.24)

var reduced_motion: bool = false

var _camera: Camera3D
var _cam_tw: Tween
var _slabs_root: Node3D
var _fleet_root: Node3D
var _path_markers_root: Node3D

var _slab_holders: Array[Node3D] = []
var _slab_shader_mats: Array[ShaderMaterial] = []
var _slab_icon_mats: Array[ShaderMaterial] = []
var _waypoint_labels: Array[Label3D] = []

var _fleet_rigs: Array = [[], []]
var _rps_textures: Dictionary = {}
var _slab_shader: Shader
var _chalk_puffs: Array[CPUParticles3D] = []
var _puff_cursor: int = 0


func _ready() -> void:
	_rps_textures = {
		DiceState.Symbol.ROCK: load("res://assets/icons/rps_rock.svg"),
		DiceState.Symbol.PAPER: load("res://assets/icons/rps_paper.svg"),
		DiceState.Symbol.SCISSORS: load("res://assets/icons/rps_scissors.svg"),
	}
	_slab_shader = load("res://assets/shaders/slate_slab.gdshader")
	_setup_studio_environment()
	_build_monolith_grid()
	_build_fleet_rigs()
	_build_chalk_puff_pool()


func grid_to_world(gp: Vector2i) -> Vector3:
	return Vector3((gp.x - 3) * CELL_STEP, 0.0, (gp.y - 3) * CELL_STEP)


func _setup_studio_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = UWPalette.DESK_PAPER
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.2
	# Linear: the pencil shaders already draw their own tone; a filmic curve would grey the paper.
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40.0, -50.0, 0.0) # low front-left key so shadows rake visibly
	sun.light_energy = 0.85
	sun.shadow_enabled = true
	sun.shadow_blur = 1.0
	sun.directional_shadow_max_distance = 32.0
	add_child(sun)

	# Graph-paper exam desk; its cast shadows are pencil-hatched (pencil_hatch.gdshaderinc)
	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(28.0, 22.0)
	floor_mesh.mesh = pm
	floor_mesh.position = Vector3(0.0, -SLAB_HEIGHT, -0.4)
	var desk_mat := ShaderMaterial.new()
	desk_mat.shader = load("res://assets/shaders/paper_desk.gdshader")
	desk_mat.set_shader_parameter("coarse_noise", UWPalette.get_coarse_noise())
	desk_mat.set_shader_parameter("fine_noise", UWPalette.get_fine_noise())
	desk_mat.set_shader_parameter("cell", CELL_STEP)
	desk_mat.set_shader_parameter("paper", UWPalette.DESK_PAPER)
	desk_mat.set_shader_parameter("rule", UWPalette.GRAPH_RULE)
	floor_mesh.material_override = desk_mat
	add_child(floor_mesh)

	# Pitched 3D Perspective Studio Camera
	_camera = Camera3D.new()
	_camera.name = "StudioCamera3D"
	_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	_camera.fov = 33.5
	_camera.position = CAMERA_BASE_POS
	add_child(_camera)
	_camera.look_at(CAMERA_BASE_TARGET, Vector3.UP)


func _build_monolith_grid() -> void:
	_slabs_root = Node3D.new()
	_slabs_root.name = "SlabsRoot"
	add_child(_slabs_root)

	_path_markers_root = Node3D.new()
	_path_markers_root.name = "PathMarkersRoot"
	add_child(_path_markers_root)

	_slab_holders.clear()
	_slab_shader_mats.clear()
	_slab_icon_mats.clear()

	var fine_tex := UWPalette.get_fine_noise()
	var skirt_mat := StandardMaterial3D.new()
	skirt_mat.albedo_color = UWPalette.SLAB_SIDE
	skirt_mat.roughness = 0.9

	for r in range(BoardState.SIZE):
		for c in range(BoardState.SIZE):
			var gp := Vector2i(c, r)
			var wpos := grid_to_world(gp)

			var slab_holder := Node3D.new()
			slab_holder.position = wpos
			_slabs_root.add_child(slab_holder)
			_slab_holders.append(slab_holder)

			# Slate side skirt
			var base_block := MeshInstance3D.new()
			var b_mesh := BoxMesh.new()
			b_mesh.size = Vector3(SLAB_SIZE, SLAB_HEIGHT, SLAB_SIZE)
			base_block.mesh = b_mesh
			base_block.position = Vector3(0.0, -SLAB_HEIGHT * 0.5, 0.0)
			base_block.material_override = skirt_mat
			slab_holder.add_child(base_block)

			# Slate top: dust, eraser wipes, and the chalk marks for each slab state
			var top_cap := MeshInstance3D.new()
			var t_q := QuadMesh.new()
			t_q.size = Vector2(SLAB_SIZE, SLAB_SIZE)
			top_cap.mesh = t_q
			top_cap.position = Vector3(0.0, 0.001, 0.0)
			top_cap.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			var smat := ShaderMaterial.new()
			smat.shader = _slab_shader
			smat.set_shader_parameter("fine_noise", fine_tex)
			smat.set_shader_parameter("coarse_noise", UWPalette.get_coarse_noise())
			top_cap.material_override = smat
			slab_holder.add_child(top_cap)
			_slab_shader_mats.append(smat)

			# RPS glyph in worn white chalk
			var icon_decal := MeshInstance3D.new()
			var i_q := QuadMesh.new()
			i_q.size = Vector2(ICON_QUAD_SIZE, ICON_QUAD_SIZE)
			icon_decal.mesh = i_q
			icon_decal.position = Vector3(0.0, 0.004, 0.0)
			icon_decal.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			var icon_mat := ShaderMaterial.new()
			icon_mat.shader = WORN_DECAL
			icon_mat.set_shader_parameter("fine_noise", fine_tex)
			icon_mat.set_shader_parameter("coarse_noise", UWPalette.get_coarse_noise())
			icon_mat.set_shader_parameter("tint", UWPalette.ICON_CHALK)
			icon_mat.set_shader_parameter("seed", Vector2(c * 0.31, r * 0.47))
			icon_decal.material_override = icon_mat
			slab_holder.add_child(icon_decal)
			_slab_icon_mats.append(icon_mat)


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
			rig.reduced_motion = reduced_motion
			rig.step_landed.connect(_on_cube_step_landed.bind(p, d))
			_fleet_rigs[p].append(rig)


func set_reduced_motion(val: bool) -> void:
	reduced_motion = val
	for p in range(2):
		for rig in _fleet_rigs[p]:
			(rig as CubeRig3D).reduced_motion = val


func play_lockdown_sweep(to_blind: bool) -> void:
	for p in range(2):
		for d in range(MatchState.FLEET_SIZE):
			var idx := p * MatchState.FLEET_SIZE + d
			(_fleet_rigs[p][d] as CubeRig3D).play_blind_sweep(to_blind, float(idx) * 0.045)


func _build_chalk_puff_pool() -> void:
	_chalk_puffs.clear()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.06, 0.06)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = UWPalette.ICON_CHALK
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = mat

	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0.78), Color(1, 1, 1, 0.0)])

	for i in range(3):
		var p := CPUParticles3D.new()
		p.name = "ChalkPuff_%d" % i
		p.mesh = quad
		p.one_shot = true
		p.emitting = false
		p.explosiveness = 0.92
		p.amount = 10
		p.lifetime = 0.28
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(0.30, 0.02, 0.30)
		p.direction = Vector3(0.0, 0.65, 0.0)
		p.spread = 115.0
		p.initial_velocity_min = 0.9
		p.initial_velocity_max = 1.5
		p.gravity = Vector3(0.0, -3.2, 0.0)
		p.damping_min = 2.0
		p.damping_max = 3.5
		p.color_ramp = ramp
		add_child(p)
		_chalk_puffs.append(p)


func _spawn_chalk_puff(gp: Vector2i) -> void:
	if reduced_motion or _chalk_puffs.is_empty():
		return
	var p := _chalk_puffs[_puff_cursor % _chalk_puffs.size()]
	_puff_cursor += 1
	p.position = grid_to_world(gp) + Vector3(0.0, 0.03, 0.0)
	p.restart()
	p.emitting = true


func _on_cube_step_landed(gp: Vector2i, step_index: int, is_final: bool, player_idx: int, die_idx: int) -> void:
	if not reduced_motion and gp.x >= 0 and gp.x < BoardState.SIZE and gp.y >= 0 and gp.y < BoardState.SIZE:
		var idx := gp.y * BoardState.SIZE + gp.x
		if idx < _slab_holders.size():
			var holder := _slab_holders[idx]
			if holder.has_meta("recoil_tw"):
				var prev_tw: Tween = holder.get_meta("recoil_tw")
				if prev_tw != null and prev_tw.is_valid():
					prev_tw.kill()
			var tw := holder.create_tween()
			holder.set_meta("recoil_tw", tw)
			tw.tween_property(holder, "position:y", -0.032, 0.04).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(holder, "position:y", 0.0, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_spawn_chalk_puff(gp)
	cube_step_landed.emit(player_idx, die_idx, gp, step_index, is_final)


func rebuild_from_match(match_state: MatchState, p0_reveal: bool, p1_reveal: bool) -> void:
	for r in range(BoardState.SIZE):
		for c in range(BoardState.SIZE):
			var gp := Vector2i(c, r)
			var idx := r * BoardState.SIZE + c
			var sym := match_state.board.get_symbol(gp)
			_slab_icon_mats[idx].set_shader_parameter("icon_tex", _rps_textures[sym])

	for p in range(2):
		var rev := p0_reveal if p == 0 else p1_reveal
		for d in range(MatchState.FLEET_SIZE):
			var rig: CubeRig3D = _fleet_rigs[p][d]
			rig.sync_from_match(match_state.dice_positions[p][d], match_state.dice_states[p][d], rev)

	refresh_board_overlays(match_state, p0_reveal, p1_reveal)


func refresh_board_overlays(match_state: MatchState, p0_reveal: bool, p1_reveal: bool) -> void:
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
			var smat: ShaderMaterial = _slab_shader_mats[idx]
			var is_chal := match_state.board.is_challenge_cell(gp)
			var is_charged := match_state.board.is_challenge_charged(gp)

			if path_cells.has(gp):
				smat.set_shader_parameter("state_mode", 3)
				smat.set_shader_parameter("accent_color", UWPalette.team_chalk(match_state.active_player))
			elif legal_cells.has(gp):
				smat.set_shader_parameter("state_mode", 2)
				smat.set_shader_parameter("accent_color", UWPalette.ICON_CHALK)
			elif is_chal:
				smat.set_shader_parameter("state_mode", 1 if is_charged else 4)
				smat.set_shader_parameter("accent_color", UWPalette.CHALLENGE_GOLD)
			else:
				smat.set_shader_parameter("state_mode", 0)

	_rebuild_waypoint_markers(path_cells, UWPalette.team_chalk(match_state.active_player))


func _rebuild_waypoint_markers(path_cells: Array[Vector2i], chalk: Color) -> void:
	for lbl in _waypoint_labels:
		lbl.queue_free()
	_waypoint_labels.clear()

	var hand := UWPalette.font_hand()
	for i in range(path_cells.size()):
		var gp := path_cells[i]
		var wpos := grid_to_world(gp)
		var lbl := Label3D.new()
		lbl.font = hand # step numbers are chalked on by the player
		lbl.text = str(i + 1)
		lbl.position = Vector3(wpos.x - 0.31, 0.012, wpos.z - 0.30)
		lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		lbl.pixel_size = 0.0038
		lbl.font_size = 56
		lbl.outline_size = 8
		lbl.modulate = chalk
		lbl.outline_modulate = UWPalette.SLAB_TOP
		_path_markers_root.add_child(lbl)
		_waypoint_labels.append(lbl)


func consume_waypoint_marker(step_index: int) -> void:
	if step_index < 0 or step_index >= _waypoint_labels.size():
		return
	var lbl := _waypoint_labels[step_index]
	if lbl == null or not is_instance_valid(lbl):
		return
	if reduced_motion:
		lbl.modulate.a = 0.25
		return
	var tw := lbl.create_tween()
	tw.tween_property(lbl, "scale", Vector3(1.35, 1.35, 1.35), 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lbl, "modulate:a", 0.25, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector3(0.85, 0.85, 0.85), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func animate_move(player_idx: int, die_idx: int, dirs: Array[Vector2i]) -> void:
	var rig: CubeRig3D = _fleet_rigs[player_idx][die_idx]
	await rig.animate_roll_path(dirs)


func animate_pivot(player_idx: int, die_idx: int, dir: Vector2i) -> void:
	var rig: CubeRig3D = _fleet_rigs[player_idx][die_idx]
	await rig.animate_in_place_pivot(dir)


func play_camera_impact(intensity: float = 0.045) -> void:
	if reduced_motion or _camera == null or not is_inside_tree():
		return
	if _cam_tw != null and _cam_tw.is_valid():
		_cam_tw.kill()
	_camera.position = CAMERA_BASE_POS
	_cam_tw = create_tween()
	_cam_tw.tween_property(_camera, "position", CAMERA_BASE_POS + Vector3(intensity, -intensity * 0.6, 0.0), 0.03)
	_cam_tw.tween_property(_camera, "position", CAMERA_BASE_POS + Vector3(-intensity * 0.6, intensity * 0.4, 0.0), 0.04)
	_cam_tw.tween_property(_camera, "position", CAMERA_BASE_POS, 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func play_round_intro_glide() -> void:
	if _camera == null or not is_inside_tree():
		return
	if _cam_tw != null and _cam_tw.is_valid():
		_cam_tw.kill()
	if reduced_motion:
		_camera.position = CAMERA_BASE_POS
		return
	_camera.position = CAMERA_BASE_POS + Vector3(0.0, 0.35, 0.45)
	_cam_tw = create_tween()
	_cam_tw.tween_property(_camera, "position", CAMERA_BASE_POS, 0.40).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func animate_landing_reveal(player_idx: int, die_idx: int, landing_pos: Vector2i, delta: int) -> void:
	flash_landing_slab(landing_pos, delta)
	if delta > 0:
		play_camera_impact(0.035)
	elif delta < 0:
		play_camera_impact(0.055)
	var rig: CubeRig3D = _fleet_rigs[player_idx][die_idx]
	await rig.animate_landing_reveal(delta)


func flash_landing_slab(gp: Vector2i, delta: int) -> void:
	if gp.x < 0 or gp.x >= BoardState.SIZE or gp.y < 0 or gp.y >= BoardState.SIZE:
		return
	var idx := gp.y * BoardState.SIZE + gp.x
	var smat: ShaderMaterial = _slab_shader_mats[idx]
	var flash_col := UWPalette.ICON_CHALK.darkened(0.45) # draw
	if delta > 0:
		flash_col = UWPalette.ICON_CHALK
	elif delta < 0:
		flash_col = UWPalette.FLEET_CRIMSON_CHALK
	smat.set_shader_parameter("state_mode", 3)
	smat.set_shader_parameter("accent_color", flash_col)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_handle_screen_click(event.position)


func _handle_screen_click(screen_pos: Vector2) -> void:
	if _camera == null:
		return
	var ray_origin := _camera.project_ray_origin(screen_pos)
	var ray_dir := _camera.project_ray_normal(screen_pos)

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

	var ground := Plane(Vector3.UP, 0.0)
	var g_hit = ground.intersects_ray(ray_origin, ray_dir)
	if g_hit == null:
		return
	var col := roundi(g_hit.x / CELL_STEP + 3.0)
	var row := roundi(g_hit.z / CELL_STEP + 3.0)
	if col >= 0 and col < BoardState.SIZE and row >= 0 and row < BoardState.SIZE:
		cell_clicked.emit(Vector2i(col, row))
