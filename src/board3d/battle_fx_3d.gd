class_name BattleFX3D
extends Node3D

var _routes_root: Node3D
var _fx_root: Node3D
var _dot_mat: StandardMaterial3D

func _ready() -> void:
	_routes_root = Node3D.new()
	add_child(_routes_root)
	_fx_root = Node3D.new()
	add_child(_fx_root)

	_dot_mat = StandardMaterial3D.new()
	_dot_mat.albedo_color = Color(0.95, 0.97, 1.0, 0.92)
	_dot_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_dot_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

func build_sea_routes() -> void:
	for c in _routes_root.get_children():
		c.queue_free()

	# Coleta todos os polígonos de terra (42 principais + 2 espelhos laterais)
	# para garantir que o pontilhado apareça SOMENTE sobre o oceano (nunca sobre a terra!)
	var all_land: Array[PackedVector2Array] = []
	for tid in MapData.get_territory_ids():
		var poly: PackedVector2Array = MapData.get_territory(tid)["polygon"]
		var padded := Geometry2D.offset_polygon(poly, 0.06)
		all_land.append(padded[0] if not padded.is_empty() else poly)

	for pair in [
		["vladivostok", WorldGeography.WRAP_VLADIVOSTOK_OFFSET],
		["alasca", WorldGeography.WRAP_ALASCA_OFFSET],
	]:
		var m_raw: PackedVector2Array = MapData.get_territory(pair[0])["polygon"]
		var m_off: Vector2 = pair[1]
		var shifted := PackedVector2Array()
		for p in m_raw:
			shifted.append(p + m_off)
		var padded_m := Geometry2D.offset_polygon(shifted, 0.06)
		all_land.append(padded_m[0] if not padded_m.is_empty() else shifted)

	for route in MapData.SEA_ROUTES:
		var a_id := str(route[0])
		var b_id := str(route[1])
		var is_wrap := bool(route[2])
		var a_pos: Vector2 = MapData.get_territory(a_id)["center"]
		var b_pos: Vector2 = MapData.get_territory(b_id)["center"]

		if is_wrap:
			var vl_left := b_pos + WorldGeography.WRAP_VLADIVOSTOK_OFFSET
			var ak_right := a_pos + WorldGeography.WRAP_ALASCA_OFFSET
			_add_ocean_dotted_line(vl_left, a_pos, all_land)
			_add_ocean_dotted_line(b_pos, ak_right, all_land)
		else:
			_add_ocean_dotted_line(a_pos, b_pos, all_land)

func show_action_arrow(from_pos: Vector3, to_pos: Vector3, color: Color, duration: float = 0.85) -> void:
	if duration <= 0.02:
		return

	var arrow_root := Node3D.new()
	_fx_root.add_child(arrow_root)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.4
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var dist := from_pos.distance_to(to_pos)
	var arc_height := clampf(dist * 0.20, 0.65, 2.0)
	var steps := 14
	var prev_pt := from_pos + Vector3(0, 0.24, 0)
	var end_pt := to_pos + Vector3(0, 0.24, 0)

	if absf(from_pos.x - to_pos.x) > 13.0:
		if from_pos.x < 0.0:
			end_pt = to_pos + Vector3(WorldGeography.WRAP_VLADIVOSTOK_OFFSET.x, 0.24, 0.0)
		else:
			end_pt = to_pos + Vector3(WorldGeography.WRAP_ALASCA_OFFSET.x, 0.24, 0.0)
		arc_height = 0.75

	var last_dir := Vector3.FORWARD
	for i in range(1, steps + 1):
		var t := float(i) / float(steps)
		var pt := prev_pt.lerp(end_pt, t)
		pt.y += sin(t * PI) * arc_height
		var prev_arc := prev_pt.lerp(end_pt, float(i - 1) / float(steps))
		prev_arc.y += sin((float(i - 1) / float(steps)) * PI) * arc_height

		var seg_vec := pt - prev_arc
		if seg_vec.length() > 0.001:
			last_dir = seg_vec.normalized()
			var seg := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.048
			cyl.bottom_radius = 0.048
			cyl.height = seg_vec.length()
			cyl.radial_segments = 8
			seg.mesh = cyl
			seg.material_override = mat
			seg.position = (prev_arc + pt) * 0.5
			seg.basis = _basis_from_y(last_dir)
			arrow_root.add_child(seg)

	var tip := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.001
	cone.bottom_radius = 0.16
	cone.height = 0.34
	cone.radial_segments = 10
	tip.mesh = cone
	tip.material_override = mat
	tip.position = end_pt
	tip.basis = _basis_from_y(last_dir)
	arrow_root.add_child(tip)

	var tw := create_tween()
	tw.tween_interval(duration * 0.6)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration * 0.4)
	tw.tween_callback(arrow_root.queue_free)

func spawn_floating_text(world_pos: Vector3, text: String, color: Color, duration: float = 1.0) -> void:
	if duration <= 0.05:
		return
	var lbl := Label3D.new()
	lbl.text = text
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.font_size = 52
	lbl.outline_size = 14
	lbl.pixel_size = 0.0072
	lbl.modulate = color
	lbl.outline_modulate = Color(0.03, 0.04, 0.08, 0.96)
	lbl.position = world_pos + Vector3(0, 0.72, 0)
	_fx_root.add_child(lbl)

	var tw := create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y + 0.88, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, duration * 0.65).set_delay(duration * 0.35)
	tw.chain().tween_callback(lbl.queue_free)

func _add_ocean_dotted_line(a2: Vector2, b2: Vector2, all_land: Array[PackedVector2Array]) -> void:
	var dist := a2.distance_to(b2)
	var count := maxi(6, int(dist / 0.18))
	var dot_mesh := SphereMesh.new()
	dot_mesh.radius = 0.028
	dot_mesh.height = 0.056
	dot_mesh.radial_segments = 8
	dot_mesh.rings = 4

	for i in range(1, count):
		var t := float(i) / float(count)
		var pt2 := a2.lerp(b2, t)
		if _is_inside_any_land(pt2, all_land):
			continue
		var m := MeshInstance3D.new()
		m.mesh = dot_mesh
		m.material_override = _dot_mat
		m.position = Vector3(pt2.x, 0.07, pt2.y)
		_routes_root.add_child(m)

static func _is_inside_any_land(pt: Vector2, all_land: Array[PackedVector2Array]) -> bool:
	for poly in all_land:
		if Geometry2D.is_point_in_polygon(pt, poly):
			return true
	return false

static func _basis_from_y(dir: Vector3) -> Basis:
	var up := dir.normalized()
	var ref := Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.95 else Vector3.RIGHT
	var x := up.cross(ref).normalized()
	var z := x.cross(up).normalized()
	return Basis(x, up, z)
