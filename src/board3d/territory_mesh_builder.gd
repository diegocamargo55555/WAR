class_name TerritoryMeshBuilder
extends RefCounted

const TILE_HEIGHT: float = 0.24

# Constrói um ArrayMesh 3D extrudado com 2 superfícies:
# - Surface 0: topo do território (colorido pela cor do jogador dono)
# - Surface 1: paredes laterais (coloridas com tom do continente)
static func build_territory_mesh(raw_polygon: PackedVector2Array) -> ArrayMesh:
	var offset_list := Geometry2D.offset_polygon(raw_polygon, -MapData.TILE_INSET)
	var poly: PackedVector2Array = offset_list[0] if not offset_list.is_empty() else raw_polygon

	var mesh := ArrayMesh.new()

	# ---- SURFACE 0: TOPO ----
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

		# No Godot 4 o front-face padrão é horário: visto de +Y, (v1-v0)x(v2-v0) aponta para -Y
		var normal := (v1 - v0).cross(v2 - v0)
		if normal.y > 0.0:
			var tmp := v1
			v1 = v2
			v2 = tmp
			var tmp_p := p1
			p1 = p2
			p2 = tmp_p

		top_st.set_normal(Vector3.UP)
		top_st.set_uv(Vector2((p0.x + 12.0) / 24.0, (p0.y + 6.5) / 13.0))
		top_st.add_vertex(v0)

		top_st.set_normal(Vector3.UP)
		top_st.set_uv(Vector2((p1.x + 12.0) / 24.0, (p1.y + 6.5) / 13.0))
		top_st.add_vertex(v1)

		top_st.set_normal(Vector3.UP)
		top_st.set_uv(Vector2((p2.x + 12.0) / 24.0, (p2.y + 6.5) / 13.0))
		top_st.add_vertex(v2)

	top_st.commit(mesh)

	# ---- SURFACE 1: PAREDES LATERAIS ----
	var side_st := SurfaceTool.new()
	side_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Determina orientação (horário vs anti-horário no plano 2D) para normais apontarem para fora
	var signed_area := _signed_area_2d(poly)
	var n := poly.size()
	for i in range(n):
		var a := poly[i]
		var b := poly[(i + 1) % n]

		var edge := b - a
		if edge.length_squared() < 0.00001:
			continue
		# Normal externa 2D
		var out_2d := Vector2(edge.y, -edge.x).normalized() if signed_area > 0.0 else Vector2(-edge.y, edge.x).normalized()
		var out_3d := Vector3(out_2d.x, 0.0, out_2d.y)

		var a_top := Vector3(a.x, TILE_HEIGHT, a.y)
		var b_top := Vector3(b.x, TILE_HEIGHT, b.y)
		var a_bot := Vector3(a.x, 0.0, a.y)
		var b_bot := Vector3(b.x, 0.0, b.y)

		# No Godot 4 o front-face padrão é horário: (v1-v0)x(v2-v0) aponta no sentido oposto à normal externa
		var test_n := (b_top - a_top).cross(a_bot - a_top)
		if test_n.dot(out_3d) <= 0.0:
			_add_quad(side_st, a_top, b_top, b_bot, a_bot, out_3d)
		else:
			_add_quad(side_st, b_top, a_top, a_bot, b_bot, out_3d)

	side_st.commit(mesh)
	return mesh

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
