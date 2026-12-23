class_name TerritoryMeshBuilder
extends RefCounted

const TILE_HEIGHT: float = 0.09
const SKIRT_BOTTOM_Y: float = 0.0

# Seleciona o polígono inset principal (maior área caso alguma ponta estreita se subdivida)
static func _inset_polygon(raw_polygon: PackedVector2Array) -> PackedVector2Array:
	var offset_list := Geometry2D.offset_polygon(raw_polygon, -MapData.TILE_INSET)
	if offset_list.is_empty():
		return raw_polygon
	if offset_list.size() == 1:
		return offset_list[0]
	var best: PackedVector2Array = offset_list[0]
	var best_area := absf(_signed_area_2d(best))
	for i in range(1, offset_list.size()):
		var a := absf(_signed_area_2d(offset_list[i]))
		if a > best_area:
			best_area = a
			best = offset_list[i]
	return best

# Constrói um ArrayMesh 3D plano e extrudado ultra-limpo (zero dobras/artefatos em ilhas):
# - Surface 0: topo plano perfeitamente triangulado com normal UP uniforme
# - Surface 1: borda lateral extrudada discreta para dar volume 3D sutil sobre o oceano
static func build_territory_mesh(raw_polygon: PackedVector2Array, _seed_val: int = 1) -> ArrayMesh:
	var poly := _inset_polygon(raw_polygon)

	var mesh := ArrayMesh.new()

	# ---- SURFACE 0: TOPO PLANO NÍTIDO ----
	var top_st := SurfaceTool.new()
	top_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var tris := Geometry2D.triangulate_polygon(poly)
	for i in range(0, tris.size(), 3):
		var p0 := poly[tris[i]]
		var p1 := poly[tris[i + 1]]
		var p2 := poly[tris[i + 2]]

		var v0 := Vector3(p0.x, TILE_HEIGHT, p0.y)
		var v1 := Vector3(p1.x, TILE_HEIGHT, p1.y)
		var v2 := Vector3(p2.x, TILE_HEIGHT, p2.y)

		# Front-face horário no Godot 4 (+Y para cima => cross.y < 0)
		if (v1 - v0).cross(v2 - v0).y > 0.0:
			var tmp := v1
			v1 = v2
			v2 = tmp
			var tmp_p := p1
			p1 = p2
			p2 = tmp_p

		for pair in [[v0, p0], [v1, p1], [v2, p2]]:
			var v: Vector3 = pair[0]
			var p: Vector2 = pair[1]
			top_st.set_normal(Vector3.UP)
			top_st.set_color(Color.WHITE)
			top_st.set_uv(Vector2((p.x + 16.2) / 32.4, (p.y + 7.0) / 14.0))
			top_st.add_vertex(v)

	top_st.commit(mesh)

	# ---- SURFACE 1: PAREDES LATERAIS EXTRUDADAS ----
	var side_st := SurfaceTool.new()
	side_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var signed_area := _signed_area_2d(poly)
	var n := poly.size()
	for i in range(n):
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var edge := b - a
		if edge.length_squared() < 0.00001:
			continue
		var out_2d := Vector2(edge.y, -edge.x).normalized() if signed_area > 0.0 else Vector2(-edge.y, edge.x).normalized()
		var out_3d := Vector3(out_2d.x, 0.0, out_2d.y)

		var a_top := Vector3(a.x, TILE_HEIGHT, a.y)
		var b_top := Vector3(b.x, TILE_HEIGHT, b.y)
		var a_bot := Vector3(a.x, SKIRT_BOTTOM_Y, a.y)
		var b_bot := Vector3(b.x, SKIRT_BOTTOM_Y, b.y)

		var test_n := (b_top - a_top).cross(a_bot - a_top)
		if test_n.dot(out_3d) <= 0.0:
			_add_quad(side_st, a_top, b_top, b_bot, a_bot, out_3d)
		else:
			_add_quad(side_st, b_top, a_top, a_bot, b_bot, out_3d)

	side_st.commit(mesh)
	return mesh

# Fita fina de fronteira interna (somente arestas compartilhadas com vizinhos — costas ficam 100% limpas!)
static func build_frontier_ribbon(raw_polygon: PackedVector2Array, frontier_mask: PackedByteArray, width: float = 0.018, y_lift: float = 0.004) -> ArrayMesh:
	var n := raw_polygon.size()
	if n < 3 or frontier_mask.size() != n:
		return ArrayMesh.new()

	var signed_area := _signed_area_2d(raw_polygon)
	var inner_pts := _compute_miter_inner(raw_polygon, width, signed_area)
	var y := TILE_HEIGHT + y_lift

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_edges := false

	for i in range(n):
		if frontier_mask[i] == 0:
			continue
		var nxt := (i + 1) % n
		var a := raw_polygon[i]
		var b := raw_polygon[nxt]
		if (b - a).length_squared() < 0.00001:
			continue
		var a_in := inner_pts[i]
		var b_in := inner_pts[nxt]
		_add_ribbon_quad(st, a, b, b_in, a_in, y)
		has_edges = true

	var m := ArrayMesh.new()
	if has_edges:
		st.commit(m)
	return m

# Fita de contorno completo com cantos em meia-esquadria (usada para hover/seleção/alvos)
static func build_border_ribbon(raw_polygon: PackedVector2Array, width: float = 0.036, y_lift: float = 0.007) -> ArrayMesh:
	var poly := _inset_polygon(raw_polygon)
	var n := poly.size()
	if n < 3:
		return ArrayMesh.new()

	var signed_area := _signed_area_2d(poly)
	var inner_pts := _compute_miter_inner(poly, width, signed_area)
	var y := TILE_HEIGHT + y_lift

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for i in range(n):
		var nxt := (i + 1) % n
		var a := poly[i]
		var b := poly[nxt]
		if (b - a).length_squared() < 0.00001:
			continue
		_add_ribbon_quad(st, a, b, inner_pts[nxt], inner_pts[i], y)

	var m := ArrayMesh.new()
	st.commit(m)
	return m

static func _compute_miter_inner(poly: PackedVector2Array, width: float, signed_area: float) -> PackedVector2Array:
	var n := poly.size()
	var out := PackedVector2Array()
	out.resize(n)
	for i in range(n):
		var prev := poly[(i - 1 + n) % n]
		var curr := poly[i]
		var nxt := poly[(i + 1) % n]
		var e0 := (curr - prev)
		var e1 := (nxt - curr)
		var n0 := _inward_normal(e0, signed_area)
		var n1 := _inward_normal(e1, signed_area)
		var miter := n0 + n1
		if miter.length_squared() < 0.0001:
			out[i] = curr + n1 * width
		else:
			miter = miter.normalized()
			var denom := maxf(0.45, miter.dot(n1))
			var miter_len := minf(width / denom, width * 2.1)
			out[i] = curr + miter * miter_len
	return out

static func _inward_normal(edge: Vector2, signed_area: float) -> Vector2:
	if edge.length_squared() < 0.000001:
		return Vector2.ZERO
	return (Vector2(-edge.y, edge.x) if signed_area > 0.0 else Vector2(edge.y, -edge.x)).normalized()

static func _add_ribbon_quad(st: SurfaceTool, a: Vector2, b: Vector2, b_in: Vector2, a_in: Vector2, y: float) -> void:
	var v0 := Vector3(a.x, y, a.y)
	var v1 := Vector3(b.x, y, b.y)
	var v2 := Vector3(b_in.x, y, b_in.y)
	var v3 := Vector3(a_in.x, y, a_in.y)
	if (v1 - v0).cross(v2 - v0).y <= 0.0:
		_add_quad(st, v0, v1, v2, v3, Vector3.UP)
	else:
		_add_quad(st, v1, v0, v3, v2, Vector3.UP)

static func _add_quad(st: SurfaceTool, v0: Vector3, v1: Vector3, v2: Vector3, v3: Vector3, normal: Vector3) -> void:
	st.set_normal(normal)
	st.set_uv(Vector2(0, 0))
	st.add_vertex(v0)
	st.set_normal(normal)
	st.set_uv(Vector2(1, 0))
	st.add_vertex(v1)
	st.set_normal(normal)
	st.set_uv(Vector2(1, 1))
	st.add_vertex(v2)

	st.set_normal(normal)
	st.set_uv(Vector2(0, 0))
	st.add_vertex(v0)
	st.set_normal(normal)
	st.set_uv(Vector2(1, 1))
	st.add_vertex(v2)
	st.set_normal(normal)
	st.set_uv(Vector2(0, 1))
	st.add_vertex(v3)

static func _signed_area_2d(poly: PackedVector2Array) -> float:
	var area := 0.0
	var n := poly.size()
	for i in range(n):
		var a := poly[i]
		var b := poly[(i + 1) % n]
		area += a.x * b.y - b.x * a.y
	return area * 0.5
