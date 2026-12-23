class_name MapTextureBaker
extends RefCounted

# Gera rapidamente (<40ms) uma textura SDF costeira a partir dos 42 polígonos do mundo:
# - Canal R: distância normalizada até a costa mais próxima (0 = costa/terra, 1 = oceano profundo)
# - Canal G: máscara de terra (1 = terra, 0 = oceano)
const TEX_W: int = 280
const TEX_H: int = 144
const MAX_DIST_PIXELS: float = 20.0

static func bake_coast_sdf(ocean_size: Vector2) -> ImageTexture:
	var half := ocean_size * 0.5
	var land := PackedByteArray()
	land.resize(TEX_W * TEX_H)
	land.fill(0)

	# 1. Rasterização scanline rápida dos 42 polígonos + 2 espelhos laterais
	for tid in MapData.get_territory_ids():
		var poly: PackedVector2Array = MapData.get_territory(tid)["polygon"]
		_rasterize_polygon(poly, land, half, ocean_size)
	for pair in [
		["vladivostok", WorldGeography.WRAP_VLADIVOSTOK_OFFSET],
		["alasca", WorldGeography.WRAP_ALASCA_OFFSET],
	]:
		var raw_p: PackedVector2Array = MapData.get_territory(pair[0])["polygon"]
		var off: Vector2 = pair[1]
		var shifted := PackedVector2Array()
		for p in raw_p:
			shifted.append(p + off)
		_rasterize_polygon(shifted, land, half, ocean_size)

	# 2. Transformada de distância Chamfer em 2 passadas (O(W*H))
	var dist := PackedFloat32Array()
	dist.resize(TEX_W * TEX_H)
	for i in range(TEX_W * TEX_H):
		dist[i] = 0.0 if land[i] > 0 else 9999.0

	# Passada frente (cima-esquerda -> baixo-direita)
	for y in range(TEX_H):
		var row := y * TEX_W
		for x in range(TEX_W):
			var idx := row + x
			var d := dist[idx]
			if d <= 0.0:
				continue
			if x > 0:
				d = minf(d, dist[idx - 1] + 1.0)
			if y > 0:
				d = minf(d, dist[idx - TEX_W] + 1.0)
				if x > 0:
					d = minf(d, dist[idx - TEX_W - 1] + 1.414)
				if x < TEX_W - 1:
					d = minf(d, dist[idx - TEX_W + 1] + 1.414)
			dist[idx] = d

	# Passada reversa (baixo-direita -> cima-esquerda)
	for y in range(TEX_H - 1, -1, -1):
		var row := y * TEX_W
		for x in range(TEX_W - 1, -1, -1):
			var idx := row + x
			var d := dist[idx]
			if d <= 0.0:
				continue
			if x < TEX_W - 1:
				d = minf(d, dist[idx + 1] + 1.0)
			if y < TEX_H - 1:
				d = minf(d, dist[idx + TEX_W] + 1.0)
				if x < TEX_W - 1:
					d = minf(d, dist[idx + TEX_W + 1] + 1.414)
				if x > 0:
					d = minf(d, dist[idx + TEX_W - 1] + 1.414)
			dist[idx] = d

	# 3. Empacota em Image FORMAT_RG8
	var bytes := PackedByteArray()
	bytes.resize(TEX_W * TEX_H * 2)
	for i in range(TEX_W * TEX_H):
		var norm_d := clampf(dist[i] / MAX_DIST_PIXELS, 0.0, 1.0)
		bytes[i * 2] = int(round(norm_d * 255.0))
		bytes[i * 2 + 1] = 255 if land[i] > 0 else 0

	var img := Image.create_from_data(TEX_W, TEX_H, false, Image.FORMAT_RG8, bytes)
	return ImageTexture.create_from_image(img)

static func _rasterize_polygon(poly: PackedVector2Array, buf: PackedByteArray, half: Vector2, ocean_size: Vector2) -> void:
	var n := poly.size()
	if n < 3:
		return

	var min_y := 99999.0
	var max_y := -99999.0
	var pts_px: Array[Vector2] = []
	pts_px.resize(n)
	for i in range(n):
		var px := ((poly[i].x + half.x) / ocean_size.x) * float(TEX_W)
		var py := ((poly[i].y + half.y) / ocean_size.y) * float(TEX_H)
		pts_px[i] = Vector2(px, py)
		min_y = minf(min_y, py)
		max_y = maxf(max_y, py)

	var y0 := maxi(0, int(floor(min_y)))
	var y1 := mini(TEX_H - 1, int(ceil(max_y)))

	for y in range(y0, y1 + 1):
		var sy := float(y) + 0.5
		var xs: Array[float] = []
		for i in range(n):
			var a := pts_px[i]
			var b := pts_px[(i + 1) % n]
			if (a.y <= sy and b.y > sy) or (b.y <= sy and a.y > sy):
				var t := (sy - a.y) / (b.y - a.y)
				xs.append(a.x + t * (b.x - a.x))
		if xs.size() < 2:
			continue
		xs.sort()
		var row := y * TEX_W
		for k in range(0, xs.size() - 1, 2):
			var x0 := maxi(0, int(floor(xs[k])))
			var x1 := mini(TEX_W - 1, int(ceil(xs[k + 1])))
			for x in range(x0, x1 + 1):
				buf[row + x] = 1
