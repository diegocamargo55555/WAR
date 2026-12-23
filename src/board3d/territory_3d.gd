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
var center_elev: float = TerritoryMeshBuilder.TILE_HEIGHT
var display_name: String = ""
var is_mirror: bool = false

var _mesh_instance: MeshInstance3D
var _frontier_instance: MeshInstance3D
var _border_instance: MeshInstance3D
var _static_body: StaticBody3D
var _top_mat: ShaderMaterial
var _side_mat: StandardMaterial3D
var _frontier_mat: StandardMaterial3D
var _border_mat: StandardMaterial3D

var _badge_root: Node3D
var _badge_disc: MeshInstance3D
var _badge_mat: StandardMaterial3D
var _troop_label: Label3D

var _owner_color_id: String = "white"
var _continent_mode: bool = false
var _troops: int = 1
var _highlight: int = HighlightState.NORMAL
var _hovered: bool = false
var _pulse_time: float = 0.0
var _elev_tween: Tween

func setup(t_data: Dictionary, seed_idx: int = 1, mirror_offset: Vector2 = Vector2.ZERO) -> void:
	territory_id = str(t_data["id"])
	continent_id = str(t_data["continent"])
	display_name = str(t_data["name"])
	is_mirror = mirror_offset != Vector2.ZERO
	name = ("Mirror_" if is_mirror else "Territory_") + territory_id

	var raw_poly: PackedVector2Array = t_data["polygon"]
	var poly := PackedVector2Array()
	for p in raw_poly:
		poly.append(p + mirror_offset)

	center_2d = t_data["center"] + mirror_offset
	center_elev = TerritoryMeshBuilder.TILE_HEIGHT

	var cdata := MapData.get_continent(continent_id)
	var cont_tint: Color = cdata["tint"]

	var frontier_mask: PackedByteArray = t_data.get("frontier_mask", PackedByteArray())
	var mesh := TerritoryMeshBuilder.build_territory_mesh(poly, seed_idx)
	var frontier_mesh := TerritoryMeshBuilder.build_frontier_ribbon(poly, frontier_mask, 0.017, 0.004)
	var border_mesh := TerritoryMeshBuilder.build_border_ribbon(poly, 0.036, 0.007)

	var shader := load("res://shaders/victoria_territory.gdshader") as Shader
	_top_mat = ShaderMaterial.new()
	if shader != null:
		_top_mat.shader = shader
	_top_mat.set_shader_parameter("continent_color", cont_tint)
	_top_mat.set_shader_parameter("continent_mode", 0.0)

	_side_mat = StandardMaterial3D.new()
	_side_mat.roughness = 0.95
	_side_mat.metallic = 0.0
	_side_mat.albedo_color = Color(0.025, 0.038, 0.095)

	# Fronteira interna fina e discreta (somente entre vizinhos — costas ficam limpas como no original!)
	_frontier_mat = StandardMaterial3D.new()
	_frontier_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_frontier_mat.albedo_color = Color(0.032, 0.045, 0.105)

	# Contorno completo de realce (exibido apenas em hover, seleção ou alvo!)
	_border_mat = StandardMaterial3D.new()
	_border_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_border_mat.albedo_color = Color(0.95, 0.98, 1.0)

	_mesh_instance = MeshInstance3D.new()
	_mesh_instance.mesh = mesh
	_mesh_instance.set_surface_override_material(0, _top_mat)
	_mesh_instance.set_surface_override_material(1, _side_mat)
	_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(_mesh_instance)

	_frontier_instance = MeshInstance3D.new()
	_frontier_instance.mesh = frontier_mesh
	_frontier_instance.material_override = _frontier_mat
	_frontier_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_frontier_instance)

	_border_instance = MeshInstance3D.new()
	_border_instance.mesh = border_mesh
	_border_instance.material_override = _border_mat
	_border_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_border_instance.visible = false
	add_child(_border_instance)

	# Colisor preciso (tanto no território real quanto na cópia espelhada lateral)
	_static_body = StaticBody3D.new()
	_static_body.set_meta("territory_id", territory_id)
	var col_shape := CollisionShape3D.new()
	col_shape.shape = mesh.create_trimesh_shape()
	_static_body.add_child(col_shape)
	add_child(_static_body)

	# Medalhão circular limpo e centralizado (sem texto borrado embaixo!)
	_badge_root = Node3D.new()
	_badge_root.position = Vector3(center_2d.x, center_elev + 0.12, center_2d.y)
	add_child(_badge_root)

	_badge_mat = StandardMaterial3D.new()
	_badge_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_badge_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_badge_mat.no_depth_test = true
	_badge_mat.render_priority = 3
	_badge_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_badge_mat.albedo_texture = _get_circle_badge_texture()
	_badge_mat.albedo_color = Color(0.16, 0.18, 0.24)

	_badge_disc = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.42, 0.42)
	_badge_disc.mesh = qm
	_badge_disc.material_override = _badge_mat
	_badge_root.add_child(_badge_disc)

	_troop_label = Label3D.new()
	_troop_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_troop_label.no_depth_test = true
	_troop_label.render_priority = 4
	_troop_label.font_size = 54
	_troop_label.outline_size = 11
	_troop_label.pixel_size = 0.0056
	_troop_label.modulate = Color.WHITE
	_troop_label.outline_modulate = Color(0.04, 0.05, 0.09, 0.98)
	_troop_label.text = "1"
	_badge_root.add_child(_troop_label)

func set_continent_mode(use_continents: bool) -> void:
	_continent_mode = use_continents
	if _top_mat != null:
		_top_mat.set_shader_parameter("continent_mode", 1.0 if use_continents else 0.0)
	_update_badge_colors()

func update_state(color_id: String, troops: int) -> void:
	var owner_changed := color_id != _owner_color_id
	var troops_changed := troops != _troops
	_owner_color_id = color_id
	_troops = troops

	var main_col := WarTypes.color_main(color_id)
	var dark_col := WarTypes.color_dark(color_id)
	_top_mat.set_shader_parameter("owner_color", main_col)
	_side_mat.albedo_color = dark_col.darkened(0.68)
	_troop_label.text = str(troops)
	_update_badge_colors()

	if owner_changed:
		_animate_bounce(1.32)
	elif troops_changed:
		_animate_bounce(1.18)

func _update_badge_colors() -> void:
	if _badge_mat == null:
		return
	if _continent_mode:
		var main_col := WarTypes.color_main(_owner_color_id)
		var txt_col := WarTypes.color_text(_owner_color_id)
		_badge_mat.albedo_color = main_col
		_troop_label.modulate = txt_col
		_troop_label.outline_modulate = Color(0.95, 0.95, 0.95, 0.8) if txt_col.r < 0.3 else Color(0.04, 0.05, 0.08, 0.98)
	else:
		# Medalhão escuro elegante de alto contraste sobre o território colorido
		var main_col := WarTypes.color_main(_owner_color_id)
		_badge_mat.albedo_color = main_col.darkened(0.58)
		_troop_label.modulate = Color.WHITE
		_troop_label.outline_modulate = Color(0.03, 0.04, 0.08, 0.98)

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
	return Vector3(center_2d.x, center_elev + position.y, center_2d.y)

func _process(delta: float) -> void:
	if _highlight in [HighlightState.ATTACK_TARGET, HighlightState.FORTIFY_TARGET, HighlightState.REINFORCE_TARGET, HighlightState.SELECTED]:
		_pulse_time += delta * 4.2
		var pulse := 0.5 + 0.5 * sin(_pulse_time)
		match _highlight:
			HighlightState.SELECTED:
				_top_mat.set_shader_parameter("highlight_color", Color(1.0, 0.92, 0.45))
				_top_mat.set_shader_parameter("highlight_strength", 0.16 + pulse * 0.12)
				_border_mat.albedo_color = Color(1.0, 0.94, 0.45)
			HighlightState.ATTACK_TARGET:
				_top_mat.set_shader_parameter("highlight_color", Color(1.0, 0.28, 0.24))
				_top_mat.set_shader_parameter("highlight_strength", 0.18 + pulse * 0.22)
				_border_mat.albedo_color = Color(1.0, 0.35 + pulse * 0.3, 0.30)
			HighlightState.FORTIFY_TARGET:
				_top_mat.set_shader_parameter("highlight_color", Color(0.24, 0.90, 1.0))
				_top_mat.set_shader_parameter("highlight_strength", 0.16 + pulse * 0.18)
				_border_mat.albedo_color = Color(0.38, 0.94, 1.0)
			HighlightState.REINFORCE_TARGET:
				# Nunca lava a cor do território durante o reforço — pulsa apenas a borda!
				_top_mat.set_shader_parameter("highlight_strength", 0.0)
				_border_mat.albedo_color = Color(0.88, 0.96, 1.0).lerp(Color(0.30, 0.95, 0.55), 0.35 + pulse * 0.55)

func _apply_visual_highlight() -> void:
	var target_y := 0.0
	_top_mat.set_shader_parameter("hover_strength", 1.0 if _hovered else 0.0)

	match _highlight:
		HighlightState.SELECTED:
			target_y = 0.09
			_border_instance.visible = true
		HighlightState.ATTACK_TARGET:
			target_y = 0.045 if not _hovered else 0.08
			_border_instance.visible = true
		HighlightState.FORTIFY_TARGET:
			target_y = 0.045 if not _hovered else 0.08
			_border_instance.visible = true
		HighlightState.REINFORCE_TARGET:
			target_y = 0.015 if not _hovered else 0.06
			_top_mat.set_shader_parameter("highlight_strength", 0.0)
			_border_instance.visible = true
		_:
			target_y = 0.05 if _hovered else 0.0
			_top_mat.set_shader_parameter("highlight_strength", 0.0)
			_border_instance.visible = _hovered
			_border_mat.albedo_color = Color(0.95, 0.98, 1.0)

	if _elev_tween and _elev_tween.is_valid():
		_elev_tween.kill()
	_elev_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_elev_tween.tween_property(self, "position:y", target_y, 0.12)

func _animate_bounce(peak_scale: float) -> void:
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_badge_root.scale = Vector3.ONE * peak_scale
	tw.tween_property(_badge_root, "scale", Vector3.ONE, 0.20)

static var _badge_tex_cache: ImageTexture = null

static func _get_circle_badge_texture() -> ImageTexture:
	if _badge_tex_cache != null:
		return _badge_tex_cache
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c := Vector2(sz * 0.5, sz * 0.5)
	var r_outer := sz * 0.48
	var r_rim := sz * 0.40
	for y in range(sz):
		for x in range(sz):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
			if d > r_outer:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			elif d > r_rim:
				var aa := clampf((r_outer - d) * 1.4, 0.0, 1.0)
				img.set_pixel(x, y, Color(0.04, 0.06, 0.12, aa * 0.92))
			else:
				var shade := 1.0 - (d / r_rim) * 0.15
				img.set_pixel(x, y, Color(shade, shade, shade, 0.94))
	_badge_tex_cache = ImageTexture.create_from_image(img)
	return _badge_tex_cache
