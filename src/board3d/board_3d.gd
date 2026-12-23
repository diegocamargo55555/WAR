class_name Board3D
extends Node3D

signal territory_clicked(territory_id: String)
signal territory_hovered(territory_id: String)

const OCEAN_SIZE := Vector2(32.4, 14.0)

var camera_rig: TableCameraRig
var battle_fx: BattleFX3D
var territories: Dictionary = {} # territory_id -> Territory3D (principais)
var mirror_territories: Dictionary = {} # territory_id -> Territory3D (espelhos de wrap lateral)

var _hovered_id: String = ""
var _pointer_over_ui: bool = false
var _continent_color_mode: bool = false

func _ready() -> void:
	_build_environment()
	_build_table_and_ocean()
	_build_territories()
	_build_continent_callouts()

	battle_fx = BattleFX3D.new()
	add_child(battle_fx)
	battle_fx.build_sea_routes()

	camera_rig = TableCameraRig.new()
	add_child(camera_rig)

func set_continent_color_mode(use_continents: bool) -> void:
	_continent_color_mode = use_continents
	for tid in territories.keys():
		territories[tid].set_continent_mode(use_continents)
	for tid in mirror_territories.keys():
		mirror_territories[tid].set_continent_mode(use_continents)

func set_pointer_over_ui(over_ui: bool) -> void:
	_pointer_over_ui = over_ui
	if over_ui and _hovered_id != "":
		_set_hover_for(_hovered_id, false)
		_hovered_id = ""
		territory_hovered.emit("")

func sync_from_state(state: GameState, highlights: Dictionary = {}) -> void:
	for tid in territories.keys():
		var owner_id := state.get_owner(tid)
		var p := state.get_player(owner_id)
		var color_id := str(p.get("color", "white"))
		var troops := state.get_troops(tid)
		var h_state := int(highlights.get(tid, Territory3D.HighlightState.NORMAL))

		var t3d: Territory3D = territories[tid]
		t3d.update_state(color_id, troops)
		t3d.set_highlight(h_state)

		if mirror_territories.has(tid):
			var m3d: Territory3D = mirror_territories[tid]
			m3d.update_state(color_id, troops)
			m3d.set_highlight(h_state)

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

func _set_hover_for(tid: String, h: bool) -> void:
	if territories.has(tid):
		territories[tid].set_hovered(h)
	if mirror_territories.has(tid):
		mirror_territories[tid].set_hovered(h)

func _unhandled_input(event: InputEvent) -> void:
	if _pointer_over_ui:
		return
	if event is InputEventMouseMotion:
		var tid := camera_rig.pick_territory(event.position)
		if tid != _hovered_id:
			if _hovered_id != "":
				_set_hover_for(_hovered_id, false)
			_hovered_id = tid
			if _hovered_id != "":
				_set_hover_for(_hovered_id, true)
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
	env.background_color = Color(0.014, 0.020, 0.078)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 1.0, 1.0)
	env.ambient_light_energy = 0.78
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = false

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-58.0, -28.0, 0.0)
	key_light.light_color = Color(1.0, 1.0, 1.0)
	key_light.light_energy = 0.55
	key_light.shadow_enabled = true
	key_light.shadow_bias = 0.03
	key_light.directional_shadow_max_distance = 62.0
	add_child(key_light)

func _build_table_and_ocean() -> void:
	var ocean := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = OCEAN_SIZE
	ocean.mesh = plane
	ocean.position = Vector3(0.0, 0.0, 0.0)

	var shader := load("res://shaders/victoria_ocean.gdshader") as Shader
	if shader != null:
		var smat := ShaderMaterial.new()
		smat.shader = shader
		var sdf_tex := MapTextureBaker.bake_coast_sdf(OCEAN_SIZE)
		smat.set_shader_parameter("coast_sdf", sdf_tex)
		ocean.material_override = smat
	else:
		var fallback := StandardMaterial3D.new()
		fallback.albedo_color = Color(0.025, 0.04, 0.12)
		ocean.material_override = fallback
	add_child(ocean)

	# Moldura escura tática minimalista ao redor do oceano noturno
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.04, 0.055, 0.11)
	frame_mat.roughness = 0.55
	frame_mat.metallic = 0.25

	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.16, 0.34, 0.55)
	trim_mat.roughness = 0.35
	trim_mat.metallic = 0.65

	var base_table := MeshInstance3D.new()
	var base_box := BoxMesh.new()
	base_box.size = Vector3(OCEAN_SIZE.x + 1.8, 0.55, OCEAN_SIZE.y + 1.8)
	base_table.mesh = base_box
	base_table.position = Vector3(0.0, -0.30, 0.0)
	base_table.material_override = frame_mat
	add_child(base_table)

	var hx := OCEAN_SIZE.x * 0.5
	var hz := OCEAN_SIZE.y * 0.5
	var trims := [
		[Vector3(0, 0.04, -hz - 0.04), Vector3(OCEAN_SIZE.x + 0.14, 0.07, 0.08)],
		[Vector3(0, 0.04, hz + 0.04), Vector3(OCEAN_SIZE.x + 0.14, 0.07, 0.08)],
		[Vector3(-hx - 0.04, 0.04, 0), Vector3(0.08, 0.07, OCEAN_SIZE.y + 0.14)],
		[Vector3(hx + 0.04, 0.04, 0), Vector3(0.08, 0.07, OCEAN_SIZE.y + 0.14)],
	]
	for tr in trims:
		var tm := MeshInstance3D.new()
		var tbx := BoxMesh.new()
		tbx.size = tr[1]
		tm.mesh = tbx
		tm.position = tr[0]
		tm.material_override = trim_mat
		add_child(tm)

func _build_territories() -> void:
	territories.clear()
	mirror_territories.clear()
	var idx := 1
	for tid in MapData.get_territory_ids():
		var tdata := MapData.get_territory(tid)
		var t3d := Territory3D.new()
		t3d.setup(tdata, idx, Vector2.ZERO)
		add_child(t3d)
		territories[tid] = t3d
		idx += 1

	# Espelhos laterais clicáveis (idênticos à imagem de referência):
	# Vladivostok à esquerda do Alasca & Alasca à direita de Vladivostok!
	var vl_mirror := Territory3D.new()
	vl_mirror.setup(MapData.get_territory("vladivostok"), 901, WorldGeography.WRAP_VLADIVOSTOK_OFFSET)
	add_child(vl_mirror)
	mirror_territories["vladivostok"] = vl_mirror

	var ak_mirror := Territory3D.new()
	ak_mirror.setup(MapData.get_territory("alasca"), 902, WorldGeography.WRAP_ALASCA_OFFSET)
	add_child(ak_mirror)
	mirror_territories["alasca"] = ak_mirror

# 6 Callouts luminosos com linhas-guia e alvo circular (idênticos à referência!)
func _build_continent_callouts() -> void:
	var callouts := [
		# [continent_id, text, icon_pos, elbow_pos, tip_pos, label_pos]
		["na", "AMÉRICA DO\nNORTE +5", Vector2(-9.58, 1.34), Vector2(-6.98, 1.34), Vector2(-6.66, 0.89), Vector2(-8.26, 0.78)],
		["sa", "AMÉRICA\nDO SUL +2", Vector2(-8.49, 3.00), Vector2(-6.58, 3.00), Vector2(-6.21, 2.63), Vector2(-7.52, 2.40)],
		["eu", "EUROPA\n+5", Vector2(2.35, -3.95), Vector2(0.26, -3.95), Vector2(0.09, -3.26), Vector2(1.22, -4.34)],
		["af", "ÁFRICA +3", Vector2(-2.55, 4.72), Vector2(-0.57, 4.72), Vector2(-0.23, 4.32), Vector2(-1.52, 4.38)],
		["as", "ÁSIA +7", Vector2(10.88, -2.18), Vector2(9.52, -2.18), Vector2(9.18, -2.85), Vector2(10.22, -2.54)],
		["oc", "OCEANIA +2", Vector2(3.55, 4.83), Vector2(6.05, 4.83), Vector2(6.52, 4.32), Vector2(4.78, 4.50)],
	]

	for c in callouts:
		var cid: String = c[0]
		var txt: String = c[1]
		var icon_p: Vector2 = c[2]
		var elbow_p: Vector2 = c[3]
		var tip_p: Vector2 = c[4]
		var lbl_p: Vector2 = c[5]
		var col: Color = MapData.get_continent(cid)["tint"]

		var mat := StandardMaterial3D.new()
		mat.albedo_color = col
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 1.15
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		var white_mat := StandardMaterial3D.new()
		white_mat.albedo_color = Color.WHITE
		white_mat.emission_enabled = true
		white_mat.emission = Color.WHITE
		white_mat.emission_energy_multiplier = 0.85
		white_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		# Segmento horizontal + segmento diagonal apontando para o continente
		_add_callout_line(Vector3(icon_p.x, 0.08, icon_p.y), Vector3(elbow_p.x, 0.08, elbow_p.y), mat)
		_add_callout_line(Vector3(elbow_p.x, 0.08, elbow_p.y), Vector3(tip_p.x, 0.14, tip_p.y), mat)

		# Alvo circular concêntrico brilhante
		var outer := MeshInstance3D.new()
		var ocyl := CylinderMesh.new()
		ocyl.top_radius = 0.26
		ocyl.bottom_radius = 0.26
		ocyl.height = 0.04
		ocyl.radial_segments = 20
		outer.mesh = ocyl
		outer.material_override = mat
		outer.position = Vector3(icon_p.x, 0.08, icon_p.y)
		add_child(outer)

		var mid := MeshInstance3D.new()
		var mcyl := CylinderMesh.new()
		mcyl.top_radius = 0.16
		mcyl.bottom_radius = 0.16
		mcyl.height = 0.05
		mcyl.radial_segments = 16
		mid.mesh = mcyl
		mid.material_override = white_mat
		mid.position = Vector3(icon_p.x, 0.085, icon_p.y)
		add_child(mid)

		var inner := MeshInstance3D.new()
		var icyl := CylinderMesh.new()
		icyl.top_radius = 0.09
		icyl.bottom_radius = 0.09
		icyl.height = 0.06
		icyl.radial_segments = 14
		inner.mesh = icyl
		inner.material_override = mat
		inner.position = Vector3(icon_p.x, 0.09, icon_p.y)
		add_child(inner)

		var lbl := Label3D.new()
		lbl.text = txt
		lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		lbl.font_size = 38
		lbl.outline_size = 10
		lbl.pixel_size = 0.0068
		lbl.modulate = Color(0.96, 0.98, 1.0)
		lbl.outline_modulate = Color(0.02, 0.03, 0.08, 0.96)
		lbl.position = Vector3(lbl_p.x, 0.10, lbl_p.y)
		add_child(lbl)

func _add_callout_line(a: Vector3, b: Vector3, mat: StandardMaterial3D) -> void:
	var v := b - a
	if v.length() < 0.01:
		return
	var seg := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.034
	cyl.bottom_radius = 0.034
	cyl.height = v.length()
	cyl.radial_segments = 8
	seg.mesh = cyl
	seg.material_override = mat
	seg.position = (a + b) * 0.5
	seg.basis = BattleFX3D._basis_from_y(v.normalized())
	add_child(seg)
