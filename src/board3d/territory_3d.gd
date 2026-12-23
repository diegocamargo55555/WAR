class_name Territory3D
extends Node3D

enum HighlightState {
	NORMAL,
	HOVER,
	SELECTED,
	ATTACK_TARGET,
	FORTIFY_TARGET,
	REINFORCE_TARGET,
}

var territory_id: String = ""
var continent_id: String = ""
var center_2d: Vector2 = Vector2.ZERO
var display_name: String = ""

var _mesh_instance: MeshInstance3D
var _static_body: StaticBody3D
var _top_mat: StandardMaterial3D
var _side_mat: StandardMaterial3D

var _troop_root: Node3D
var _troop_mesh_mat: StandardMaterial3D
var _troop_accent_mat: StandardMaterial3D
var _troop_tier: int = -1
var _troop_label: Label3D
var _name_label: Label3D

var _owner_color_id: String = "white"
var _troops: int = 1
var _highlight: int = HighlightState.NORMAL
var _hovered: bool = false
var _pulse_time: float = 0.0
var _elev_tween: Tween

func setup(t_data: Dictionary) -> void:
	territory_id = str(t_data["id"])
	continent_id = str(t_data["continent"])
	center_2d = t_data["center"]
	display_name = str(t_data["name"])
	name = "Territory_" + territory_id

	var cdata := MapData.get_continent(continent_id)
	var cont_tint: Color = cdata["tint"]

	var mesh := TerritoryMeshBuilder.build_territory_mesh(t_data["polygon"])

	_top_mat = StandardMaterial3D.new()
	_top_mat.roughness = 0.55
	_top_mat.metallic = 0.08
	_top_mat.albedo_color = Color(0.5, 0.5, 0.5)

	_side_mat = StandardMaterial3D.new()
	_side_mat.roughness = 0.65
	_side_mat.metallic = 0.15
	_side_mat.albedo_color = cont_tint.darkened(0.28)

	_mesh_instance = MeshInstance3D.new()
	_mesh_instance.mesh = mesh
	_mesh_instance.set_surface_override_material(0, _top_mat)
	_mesh_instance.set_surface_override_material(1, _side_mat)
	_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(_mesh_instance)

	# Colisor exato para raycast 3D do mouse
	_static_body = StaticBody3D.new()
	_static_body.set_meta("territory_id", territory_id)
	var col_shape := CollisionShape3D.new()
	col_shape.shape = mesh.create_trimesh_shape()
	_static_body.add_child(col_shape)
	add_child(_static_body)

	# Miniatura 3D de tropa + rótulos no centro do território
	_troop_root = Node3D.new()
	_troop_root.position = Vector3(center_2d.x, TerritoryMeshBuilder.TILE_HEIGHT, center_2d.y)
	add_child(_troop_root)

	_troop_mesh_mat = StandardMaterial3D.new()
	_troop_mesh_mat.roughness = 0.35
	_troop_mesh_mat.metallic = 0.22

	_troop_accent_mat = StandardMaterial3D.new()
	_troop_accent_mat.albedo_color = Color(0.92, 0.78, 0.32)
	_troop_accent_mat.roughness = 0.28
	_troop_accent_mat.metallic = 0.65

	_troop_label = Label3D.new()
	_troop_label.position = Vector3(center_2d.x, TerritoryMeshBuilder.TILE_HEIGHT + 0.58, center_2d.y)
	_troop_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_troop_label.no_depth_test = true
	_troop_label.font_size = 54
	_troop_label.outline_size = 14
	_troop_label.pixel_size = 0.0068
	_troop_label.modulate = Color.WHITE
	_troop_label.outline_modulate = Color(0.05, 0.07, 0.11, 0.95)
	_troop_label.text = "1"
	add_child(_troop_label)

	_name_label = Label3D.new()
	_name_label.position = Vector3(center_2d.x, TerritoryMeshBuilder.TILE_HEIGHT + 0.03, center_2d.y + 0.38)
	_name_label.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_name_label.font_size = 28
	_name_label.outline_size = 9
	_name_label.pixel_size = 0.0056
	_name_label.modulate = Color(0.96, 0.97, 1.0, 0.92)
	_name_label.outline_modulate = Color(0.04, 0.06, 0.09, 0.95)
	_name_label.text = display_name
	add_child(_name_label)

	_rebuild_troop_model(0)

func update_state(color_id: String, troops: int) -> void:
	var owner_changed := color_id != _owner_color_id
	var troops_changed := troops != _troops
	_owner_color_id = color_id
	_troops = troops

	var main_col := WarTypes.color_main(color_id)
	var dark_col := WarTypes.color_dark(color_id)
	var cont_tint: Color = MapData.get_continent(continent_id)["tint"]

	# Mistura leve com o tom do continente para manter identidade visual rica
	_top_mat.albedo_color = main_col.lerp(cont_tint, 0.14)
	_troop_mesh_mat.albedo_color = main_col.lightened(0.10)
	_side_mat.albedo_color = cont_tint.lerp(dark_col, 0.38)

	_troop_label.text = str(troops)
	_troop_label.modulate = Color(1.0, 0.96, 0.78) if troops >= 10 else Color.WHITE

	var tier := 0 if troops < 5 else (1 if troops < 10 else 2)
	if tier != _troop_tier:
		_rebuild_troop_model(tier)

	if owner_changed:
		_animate_bounce(1.32)
	elif troops_changed:
		_animate_bounce(1.16)

func set_highlight(state: int) -> void:
	if _highlight == state:
		return
	_highlight = state
	_apply_visual_highlight()

func set_hovered(h: bool) -> void:
	if _hovered == h:
		return
	_hovered = h
	_apply_visual_highlight()

func get_top_world_pos() -> Vector3:
	return Vector3(center_2d.x, TerritoryMeshBuilder.TILE_HEIGHT + position.y, center_2d.y)

func _process(delta: float) -> void:
	if _highlight in [HighlightState.ATTACK_TARGET, HighlightState.FORTIFY_TARGET, HighlightState.REINFORCE_TARGET, HighlightState.SELECTED]:
		_pulse_time += delta * 4.2
		var pulse := 0.5 + 0.5 * sin(_pulse_time)
		match _highlight:
			HighlightState.SELECTED:
				_top_mat.emission = Color(1.0, 0.84, 0.30)
				_top_mat.emission_energy_multiplier = 0.14 + pulse * 0.14
			HighlightState.ATTACK_TARGET:
				_top_mat.emission = Color(1.0, 0.22, 0.18)
				_top_mat.emission_energy_multiplier = 0.16 + pulse * 0.24
			HighlightState.FORTIFY_TARGET:
				_top_mat.emission = Color(0.18, 0.82, 0.96)
				_top_mat.emission_energy_multiplier = 0.14 + pulse * 0.20
			HighlightState.REINFORCE_TARGET:
				_top_mat.emission = Color(0.30, 0.92, 0.48)
				_top_mat.emission_energy_multiplier = 0.08 + pulse * 0.12
	elif _hovered:
		_top_mat.emission_enabled = true
		_top_mat.emission = Color(0.95, 0.96, 1.0)
		_top_mat.emission_energy_multiplier = 0.20

func _apply_visual_highlight() -> void:
	var target_y := 0.0
	match _highlight:
		HighlightState.SELECTED:
			target_y = 0.22
			_top_mat.emission_enabled = true
		HighlightState.ATTACK_TARGET:
			target_y = 0.11 if not _hovered else 0.18
			_top_mat.emission_enabled = true
		HighlightState.FORTIFY_TARGET:
			target_y = 0.10 if not _hovered else 0.17
			_top_mat.emission_enabled = true
		HighlightState.REINFORCE_TARGET:
			target_y = 0.05 if not _hovered else 0.15
			_top_mat.emission_enabled = true
		_:
			if _hovered:
				target_y = 0.12
				_top_mat.emission_enabled = true
				_top_mat.emission = Color(0.95, 0.96, 1.0)
				_top_mat.emission_energy_multiplier = 0.20
			else:
				target_y = 0.0
				_top_mat.emission_enabled = false
				_top_mat.emission_energy_multiplier = 0.0

	if _elev_tween and _elev_tween.is_valid():
		_elev_tween.kill()
	_elev_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_elev_tween.tween_property(self, "position:y", target_y, 0.14)

func _animate_bounce(peak_scale: float) -> void:
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_troop_root.scale = Vector3.ONE * peak_scale
	tw.tween_property(_troop_root, "scale", Vector3.ONE, 0.22)

func _rebuild_troop_model(tier: int) -> void:
	_troop_tier = tier
	for child in _troop_root.get_children():
		child.queue_free()

	# Base de ficha de tabuleiro
	var base := MeshInstance3D.new()
	var base_cyl := CylinderMesh.new()
	base_cyl.top_radius = 0.20
	base_cyl.bottom_radius = 0.23
	base_cyl.height = 0.07
	base_cyl.radial_segments = 16
	base.mesh = base_cyl
	base.position.y = 0.035
	base.material_override = _troop_accent_mat if tier == 2 else _troop_mesh_mat
	_troop_root.add_child(base)

	if tier == 0:
		# Infantaria estilizada (peão tático)
		var body := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.06
		cone.bottom_radius = 0.14
		cone.height = 0.24
		cone.radial_segments = 12
		body.mesh = cone
		body.position.y = 0.18
		body.material_override = _troop_mesh_mat
		_troop_root.add_child(body)

		var head := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.085
		sph.height = 0.17
		sph.radial_segments = 12
		sph.rings = 8
		head.mesh = sph
		head.position.y = 0.34
		head.material_override = _troop_mesh_mat
		_troop_root.add_child(head)
	elif tier == 1:
		# Blindado leve estilizado (5–9 tropas)
		var hull := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.32, 0.13, 0.22)
		hull.mesh = box
		hull.position.y = 0.13
		hull.material_override = _troop_mesh_mat
		_troop_root.add_child(hull)

		var turret := MeshInstance3D.new()
		var t_cyl := CylinderMesh.new()
		t_cyl.top_radius = 0.09
		t_cyl.bottom_radius = 0.11
		t_cyl.height = 0.11
		t_cyl.radial_segments = 12
		turret.mesh = t_cyl
		turret.position.y = 0.24
		turret.material_override = _troop_accent_mat
		_troop_root.add_child(turret)

		var barrel := MeshInstance3D.new()
		var b_cyl := CylinderMesh.new()
		b_cyl.top_radius = 0.025
		b_cyl.bottom_radius = 0.028
		b_cyl.height = 0.22
		barrel.mesh = b_cyl
		barrel.rotation_degrees = Vector3(0, 0, 90)
		barrel.position = Vector3(0.14, 0.25, 0)
		barrel.material_override = _troop_accent_mat
		_troop_root.add_child(barrel)
	else:
		# Cidadela / Exército Pesado (10+ tropas)
		var tower := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.15
		cyl.bottom_radius = 0.19
		cyl.height = 0.32
		cyl.radial_segments = 8
		tower.mesh = cyl
		tower.position.y = 0.22
		tower.material_override = _troop_mesh_mat
		_troop_root.add_child(tower)

		var crown := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.11
		torus.outer_radius = 0.18
		crown.mesh = torus
		crown.position.y = 0.38
		crown.material_override = _troop_accent_mat
		_troop_root.add_child(crown)
