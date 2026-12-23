class_name Board3D
extends Node3D

signal territory_clicked(territory_id: String)
signal territory_hovered(territory_id: String)

var camera_rig: TableCameraRig
var battle_fx: BattleFX3D
var territories: Dictionary = {} # territory_id -> Territory3D

var _hovered_id: String = ""
var _pointer_over_ui: bool = false

func _ready() -> void:
	_build_environment()
	_build_table_and_ocean()
	_build_territories()
	_build_continent_labels()

	battle_fx = BattleFX3D.new()
	add_child(battle_fx)
	battle_fx.build_sea_routes()

	camera_rig = TableCameraRig.new()
	add_child(camera_rig)

func set_pointer_over_ui(over_ui: bool) -> void:
	_pointer_over_ui = over_ui
	if over_ui and _hovered_id != "":
		territories[_hovered_id].set_hovered(false)
		_hovered_id = ""
		territory_hovered.emit("")

func sync_from_state(state: GameState, highlights: Dictionary = {}) -> void:
	for tid in territories.keys():
		var t3d: Territory3D = territories[tid]
		var owner_id := state.get_owner(tid)
		var p := state.get_player(owner_id)
		var color_id := str(p.get("color", "white"))
		t3d.update_state(color_id, state.get_troops(tid))
		var h_state := int(highlights.get(tid, Territory3D.HighlightState.NORMAL))
		t3d.set_highlight(h_state)

func show_attack_fx(from_id: String, to_id: String, attacker_color: String, atk_losses: int, def_losses: int, conquered: bool, speed: int) -> void:
	if not territories.has(from_id) or not territories.has(to_id):
		return
	var from_pos: Vector3 = territories[from_id].get_top_world_pos()
	var to_pos: Vector3 = territories[to_id].get_top_world_pos()
	var dur := 0.85 if speed == WarTypes.AISpeed.NORMAL else (0.42 if speed == WarTypes.AISpeed.FAST else (0.16 if speed == WarTypes.AISpeed.VERY_FAST else 0.0))
	if dur <= 0.0:
		return

	battle_fx.show_action_arrow(from_pos, to_pos, WarTypes.color_light(attacker_color), dur)
	if atk_losses > 0:
		battle_fx.spawn_floating_text(from_pos, "-%d" % atk_losses, Color(1.0, 0.36, 0.36), dur * 1.1)
	if conquered:
		battle_fx.spawn_floating_text(to_pos, "CONQUISTADO!", Color(1.0, 0.86, 0.28), dur * 1.35)
	elif def_losses > 0:
		battle_fx.spawn_floating_text(to_pos, "-%d" % def_losses, Color(1.0, 0.78, 0.25), dur * 1.1)

	if speed <= WarTypes.AISpeed.FAST:
		camera_rig.focus_soft((from_pos + to_pos) * 0.5)

func show_fortify_fx(from_id: String, to_id: String, amount: int, speed: int) -> void:
	if not territories.has(from_id) or not territories.has(to_id):
		return
	var dur := 0.65 if speed == WarTypes.AISpeed.NORMAL else (0.30 if speed == WarTypes.AISpeed.FAST else 0.0)
	if dur <= 0.0:
		return
	battle_fx.show_action_arrow(territories[from_id].get_top_world_pos(), territories[to_id].get_top_world_pos(), Color(0.25, 0.86, 1.0), dur)
	battle_fx.spawn_floating_text(territories[to_id].get_top_world_pos(), "+%d" % amount, Color(0.45, 0.94, 1.0), dur)

func show_reinforce_fx(tid: String, amount: int, speed: int) -> void:
	if not territories.has(tid):
		return
	var dur := 0.75 if speed == WarTypes.AISpeed.NORMAL else (0.35 if speed == WarTypes.AISpeed.FAST else 0.0)
	if dur <= 0.0:
		return
	battle_fx.spawn_floating_text(territories[tid].get_top_world_pos(), "+%d" % amount, Color(0.42, 0.96, 0.55), dur)

func _unhandled_input(event: InputEvent) -> void:
	if _pointer_over_ui:
		return
	if event is InputEventMouseMotion:
		var tid := camera_rig.pick_territory(event.position)
		if tid != _hovered_id:
			if _hovered_id != "" and territories.has(_hovered_id):
				territories[_hovered_id].set_hovered(false)
			_hovered_id = tid
			if _hovered_id != "" and territories.has(_hovered_id):
				territories[_hovered_id].set_hovered(true)
			territory_hovered.emit(_hovered_id)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var tid := camera_rig.pick_territory(mb.position)
			if tid != "":
				territory_clicked.emit(tid)

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.035, 0.055, 0.09)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.68, 0.76, 0.88)
	env.ambient_light_energy = 0.44
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.30
	env.glow_bloom = 0.08

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	# Luz principal quente (sol inclinado)
	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-52.0, -32.0, 0.0)
	key_light.light_color = Color(1.0, 0.96, 0.88)
	key_light.light_energy = 1.05
	key_light.shadow_enabled = true
	key_light.shadow_bias = 0.04
	key_light.directional_shadow_max_distance = 45.0
	add_child(key_light)

	# Luz de preenchimento fria suave
	var fill_light := DirectionalLight3D.new()
	fill_light.rotation_degrees = Vector3(-35.0, 145.0, 0.0)
	fill_light.light_color = Color(0.55, 0.72, 0.96)
	fill_light.light_energy = 0.45
	fill_light.shadow_enabled = false
	add_child(fill_light)

func _build_table_and_ocean() -> void:
	# Plano do oceano estilizado
	var ocean := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(26.0, 14.4)
	ocean.mesh = plane
	ocean.position = Vector3(0.0, 0.0, 0.0)

	var shader := load("res://shaders/ocean.gdshader") as Shader
	if shader != null:
		var smat := ShaderMaterial.new()
		smat.shader = shader
		ocean.material_override = smat
	else:
		var fallback := StandardMaterial3D.new()
		fallback.albedo_color = Color(0.07, 0.16, 0.27)
		ocean.material_override = fallback
	add_child(ocean)

	# Moldura de mesa tática (madeira/ardósia escura com friso dourado)
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.11, 0.10, 0.09)
	frame_mat.roughness = 0.72
	frame_mat.metallic = 0.12

	var brass_mat := StandardMaterial3D.new()
	brass_mat.albedo_color = Color(0.76, 0.62, 0.28)
	brass_mat.roughness = 0.32
	brass_mat.metallic = 0.72

	var base_table := MeshInstance3D.new()
	var base_box := BoxMesh.new()
	base_box.size = Vector3(28.0, 0.6, 16.4)
	base_table.mesh = base_box
	base_table.position = Vector3(0.0, -0.32, 0.0)
	base_table.material_override = frame_mat
	add_child(base_table)

	# 4 bordas elevadas da moldura
	var borders := [
		[Vector3(0, 0.14, -7.55), Vector3(27.8, 0.34, 0.75)],
		[Vector3(0, 0.14, 7.55), Vector3(27.8, 0.34, 0.75)],
		[Vector3(-13.4, 0.14, 0), Vector3(0.85, 0.34, 15.8)],
		[Vector3(13.4, 0.14, 0), Vector3(0.85, 0.34, 15.8)],
	]
	for b in borders:
		var m := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = b[1]
		m.mesh = bx
		m.position = b[0]
		m.material_override = frame_mat
		add_child(m)

	# Filete dourado interno
	var trims := [
		[Vector3(0, 0.05, -7.15), Vector3(26.1, 0.08, 0.08)],
		[Vector3(0, 0.05, 7.15), Vector3(26.1, 0.08, 0.08)],
		[Vector3(-12.98, 0.05, 0), Vector3(0.08, 0.08, 14.4)],
		[Vector3(12.98, 0.05, 0), Vector3(0.08, 0.08, 14.4)],
	]
	for tr in trims:
		var tm := MeshInstance3D.new()
		var tbx := BoxMesh.new()
		tbx.size = tr[1]
		tm.mesh = tbx
		tm.position = tr[0]
		tm.material_override = brass_mat
		add_child(tm)

func _build_territories() -> void:
	territories.clear()
	for tid in MapData.get_territory_ids():
		var t3d := Territory3D.new()
		t3d.setup(MapData.get_territory(tid))
		add_child(t3d)
		territories[tid] = t3d

func _build_continent_labels() -> void:
	var placements := {
		"na": Vector3(-8.5, 0.06, -5.95),
		"sa": Vector3(-9.4, 0.06, 4.35),
		"eu": Vector3(-0.3, 0.06, -5.95),
		"af": Vector3(-2.6, 0.06, 4.75),
		"as": Vector3(6.8, 0.06, -5.95),
		"oc": Vector3(8.7, 0.06, 6.25),
	}
	for cid in placements.keys():
		var cdata := MapData.get_continent(cid)
		var lbl := Label3D.new()
		lbl.text = "%s (+%d)" % [str(cdata["name"]).to_upper(), int(cdata["bonus"])]
		lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		lbl.font_size = 34
		lbl.outline_size = 8
		lbl.pixel_size = 0.0068
		var tint: Color = cdata["tint"]
		lbl.modulate = tint.lightened(0.35)
		lbl.outline_modulate = Color(0.03, 0.06, 0.11, 0.92)
		lbl.position = placements[cid]
		add_child(lbl)
