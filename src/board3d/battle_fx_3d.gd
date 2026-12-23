class_name BattleFX3D
extends Node3D

var _routes_root: Node3D
var _fx_root: Node3D
var _route_mat: StandardMaterial3D

func _ready() -> void:
	_routes_root = Node3D.new()
	add_child(_routes_root)
	_fx_root = Node3D.new()
	add_child(_fx_root)

	_route_mat = StandardMaterial3D.new()
	_route_mat.albedo_color = Color(0.68, 0.84, 0.96, 0.55)
	_route_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_route_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_route_mat.no_depth_test = false

func build_sea_routes() -> void:
	for c in _routes_root.get_children():
		c.queue_free()

	for route in MapData.SEA_ROUTES:
		var a_id := str(route[0])
		var b_id := str(route[1])
		var is_wrap := bool(route[2])
		var a_pos: Vector2 = MapData.get_territory(a_id)["center"]
		var b_pos: Vector2 = MapData.get_territory(b_id)["center"]

		if is_wrap:
			# Rota transpacífica Alasca <-> Vladivostok nas bordas oeste e leste
			_add_dashed_arc(Vector3(a_pos.x, 0.14, a_pos.y), Vector3(-12.35, 0.14, a_pos.y), 0.18)
			_add_dashed_arc(Vector3(b_pos.x, 0.14, b_pos.y), Vector3(12.35, 0.14, b_pos.y), 0.18)
			_add_wrap_badge(Vector3(-12.1, 0.32, a_pos.y - 0.55), "◄ VLADIVOSTOK")
			_add_wrap_badge(Vector3(12.1, 0.32, b_pos.y - 0.55), "ALASCA ►")
		else:
			_add_dashed_arc(Vector3(a_pos.x, 0.12, a_pos.y), Vector3(b_pos.x, 0.12, b_pos.y), 0.16)

func show_action_arrow(from_pos: Vector3, to_pos: Vector3, color: Color, duration: float = 0.85) -> void:
	if duration <= 0.02:
		return

	var arrow_root := Node3D.new()
	_fx_root.add_child(arrow_root)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.6
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	# Trata rota transpacífica (distância X > 14) como duas setas saindo pelas bordas
	var dist := from_pos.distance_to(to_pos)
	var arc_height := clampf(dist * 0.22, 0.7, 2.4)
	var steps := 14
	var prev_pt := from_pos + Vector3(0, 0.28, 0)
	var end_pt := to_pos + Vector3(0, 0.28, 0)

	if absf(from_pos.x - to_pos.x) > 14.0:
		var edge_x := -12.3 if from_pos.x < 0.0 else 12.3
		end_pt = Vector3(edge_x, 0.35, from_pos.z)
		arc_height = 0.5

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
			cyl.top_radius = 0.055
			cyl.bottom_radius = 0.055
			cyl.height = seg_vec.length()
			cyl.radial_segments = 8
			seg.mesh = cyl
			seg.material_override = mat
			seg.position = (prev_arc + pt) * 0.5
			seg.basis = _basis_from_y(last_dir)
			arrow_root.add_child(seg)

	# Ponta da seta
	var tip := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.001
	cone.bottom_radius = 0.17
	cone.height = 0.36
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
	lbl.pixel_size = 0.0075
	lbl.modulate = color
	lbl.outline_modulate = Color(0.04, 0.05, 0.08, 0.95)
	lbl.position = world_pos + Vector3(0, 0.85, 0)
	_fx_root.add_child(lbl)

	var tw := create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y + 0.95, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, duration * 0.65).set_delay(duration * 0.35)
	tw.chain().tween_callback(lbl.queue_free)

func _add_dashed_arc(p0: Vector3, p1: Vector3, height: float) -> void:
	var dist := p0.distance_to(p1)
	var dashes := maxi(3, int(dist / 0.42))
	for i in range(dashes):
		var t0 := float(i) / float(dashes)
		var t1 := minf(1.0, t0 + 0.55 / float(dashes))
		var a := p0.lerp(p1, t0)
		a.y += sin(t0 * PI) * height
		var b := p0.lerp(p1, t1)
		b.y += sin(t1 * PI) * height
		var v := b - a
		if v.length() < 0.01:
			continue
		var seg := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.028
		cyl.bottom_radius = 0.028
		cyl.height = v.length()
		cyl.radial_segments = 6
		seg.mesh = cyl
		seg.material_override = _route_mat
		seg.position = (a + b) * 0.5
		seg.basis = _basis_from_y(v.normalized())
		_routes_root.add_child(seg)

func _add_wrap_badge(pos: Vector3, text: String) -> void:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.rotation_degrees = Vector3(-90, 0, 0)
	lbl.font_size = 24
	lbl.outline_size = 8
	lbl.pixel_size = 0.0055
	lbl.modulate = Color(0.76, 0.90, 1.0, 0.85)
	lbl.outline_modulate = Color(0.03, 0.06, 0.12, 0.9)
	lbl.position = pos
	_routes_root.add_child(lbl)

static func _basis_from_y(dir: Vector3) -> Basis:
	var up := dir.normalized()
	var ref := Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.95 else Vector3.RIGHT
	var x := up.cross(ref).normalized()
	var z := x.cross(up).normalized()
	return Basis(x, up, z)
