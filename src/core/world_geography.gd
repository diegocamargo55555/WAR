class_name WorldGeography
extends RefCounted

# Geografia cartográfica low-poly fiel ao mapa original do War:
# - Silhuetas litorâneas recortadas (baías, penínsulas, estreitos e ilhas fiéis ao original)
# - Fronteiras internas 100% compartilhadas vértice-a-vértice (zero lacunas, zero sobreposições)
# - Máscara topológica por aresta: 1 = fronteira interna compartilhada, 0 = borda costeira

const WRAP_VLADIVOSTOK_OFFSET := Vector2(-20.80, 0.0)
const WRAP_ALASCA_OFFSET := Vector2(20.80, 0.0)

static func build_all_shapes() -> Dictionary:
	var shapes := {}

	# =========================================================================
	# AMÉRICA DO NORTE (9)
	# =========================================================================
	shapes["alasca"] = {
		"center": Vector2(-8.337, -4.333),
		"polygon": PackedVector2Array([
			Vector2(-7.207, -4.462), Vector2(-7.236, -4.347), Vector2(-7.493, -4.147), Vector2(-7.436, -3.575), Vector2(-7.493, -3.461),
			Vector2(-8.351, -3.575), Vector2(-8.380, -3.661), Vector2(-8.694, -3.718), Vector2(-9.181, -3.718), Vector2(-9.381, -3.546),
			Vector2(-9.981, -3.432), Vector2(-9.867, -3.604), Vector2(-9.638, -3.661), Vector2(-9.695, -4.147), Vector2(-9.467, -4.376),
			Vector2(-9.152, -4.404), Vector2(-9.352, -4.519), Vector2(-9.352, -4.690), Vector2(-8.895, -4.662), Vector2(-8.895, -4.776),
			Vector2(-9.009, -4.833), Vector2(-8.923, -5.005), Vector2(-8.122, -5.062), Vector2(-7.350, -4.433),
		]),
		"frontier_mask": PackedByteArray([1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
	}
	shapes["mackenzie"] = {
		"center": Vector2(-6.821, -3.847),
		"polygon": PackedVector2Array([
			Vector2(-5.606, -2.860), Vector2(-6.464, -3.117), Vector2(-7.264, -3.260), Vector2(-7.436, -3.346), Vector2(-7.493, -3.461),
			Vector2(-7.436, -3.575), Vector2(-7.493, -4.147), Vector2(-7.236, -4.347), Vector2(-7.207, -4.462), Vector2(-6.721, -4.490),
			Vector2(-6.692, -4.347), Vector2(-6.435, -4.347), Vector2(-6.149, -4.090), Vector2(-6.120, -3.918), Vector2(-5.920, -3.890),
			Vector2(-5.834, -3.775), Vector2(-5.720, -3.975), Vector2(-5.463, -4.061), Vector2(-5.148, -4.004), Vector2(-4.976, -4.118),
			Vector2(-4.891, -4.261), Vector2(-4.948, -4.404), Vector2(-4.891, -4.547), Vector2(-4.404, -4.547), Vector2(-4.347, -4.261),
			Vector2(-4.204, -4.233), Vector2(-4.204, -4.033), Vector2(-3.890, -4.004), Vector2(-3.604, -3.747), Vector2(-3.661, -3.461),
			Vector2(-3.632, -3.375), Vector2(-3.489, -3.375), Vector2(-3.489, -3.232), Vector2(-3.861, -2.917), Vector2(-4.204, -3.003),
			Vector2(-4.261, -3.203), Vector2(-4.376, -3.146), Vector2(-5.148, -3.203),
		]),
		"frontier_mask": PackedByteArray([1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
	}
	shapes["vancouver"] = {
		"center": Vector2(-7.536, -2.846),
		"polygon": PackedVector2Array([
			Vector2(-8.351, -3.575), Vector2(-7.493, -3.461), Vector2(-7.436, -3.346), Vector2(-7.264, -3.260), Vector2(-6.464, -3.117),
			Vector2(-5.606, -2.860), Vector2(-5.606, -2.831), Vector2(-5.777, -2.774), Vector2(-6.263, -2.317), Vector2(-6.292, -2.059),
			Vector2(-6.464, -2.031), Vector2(-8.065, -2.288), Vector2(-8.008, -2.431), Vector2(-8.151, -2.545), Vector2(-8.151, -3.175),
			Vector2(-8.265, -3.232), Vector2(-8.265, -3.489),
		]),
		"frontier_mask": PackedByteArray([1, 1, 1, 1, 1, 0, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0]),
	}
	shapes["ottawa"] = {
		"center": Vector2(-5.677, -2.274),
		"polygon": PackedVector2Array([
			Vector2(-5.606, -2.831), Vector2(-5.377, -2.545), Vector2(-5.034, -2.402), Vector2(-5.005, -2.202), Vector2(-5.034, -2.088),
			Vector2(-4.891, -1.973), Vector2(-4.833, -1.745), Vector2(-4.576, -1.516), Vector2(-5.548, -1.344), Vector2(-5.606, -1.659),
			Vector2(-5.720, -1.773), Vector2(-6.035, -1.888), Vector2(-6.120, -2.002), Vector2(-6.292, -2.059), Vector2(-6.263, -2.317),
			Vector2(-5.777, -2.774),
		]),
		"frontier_mask": PackedByteArray([0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]),
	}
	shapes["labrador"] = {
		"center": Vector2(-4.276, -2.131),
		"polygon": PackedVector2Array([
			Vector2(-4.547, -1.516), Vector2(-4.576, -1.516), Vector2(-4.833, -1.745), Vector2(-4.891, -1.973), Vector2(-5.034, -2.088),
			Vector2(-5.005, -2.202), Vector2(-4.862, -2.374), Vector2(-4.690, -2.402), Vector2(-4.433, -2.889), Vector2(-4.147, -2.803),
			Vector2(-3.975, -2.545), Vector2(-3.661, -2.603), Vector2(-3.632, -2.259), Vector2(-3.432, -2.088), Vector2(-3.432, -1.916),
			Vector2(-4.004, -1.716), Vector2(-3.947, -1.487), Vector2(-4.033, -1.373), Vector2(-4.347, -1.316), Vector2(-4.462, -1.401),
			Vector2(-4.462, -1.516),
		]),
		"frontier_mask": PackedByteArray([1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
	}
	shapes["california"] = {
		"center": Vector2(-7.565, -1.387),
		"polygon": PackedVector2Array([
			Vector2(-8.065, -2.288), Vector2(-6.464, -2.031), Vector2(-6.292, -2.059), Vector2(-6.120, -2.002), Vector2(-6.035, -1.888),
			Vector2(-6.092, -1.773), Vector2(-6.321, -1.630), Vector2(-6.321, -1.401), Vector2(-6.635, -1.087), Vector2(-7.036, -0.944),
			Vector2(-7.264, -0.744), Vector2(-7.407, -0.515), Vector2(-7.550, -0.515), Vector2(-7.751, -0.715), Vector2(-7.922, -0.744),
			Vector2(-7.979, -0.686), Vector2(-7.979, -0.744), Vector2(-8.180, -0.801), Vector2(-8.237, -0.887), Vector2(-8.380, -0.887),
			Vector2(-8.408, -0.829), Vector2(-8.466, -0.829), Vector2(-8.408, -1.001), Vector2(-8.551, -1.201), Vector2(-8.551, -1.630),
			Vector2(-8.180, -2.202), Vector2(-8.008, -2.174),
		]),
		"frontier_mask": PackedByteArray([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0]),
	}
	shapes["nova_york"] = {
		"center": Vector2(-5.963, -1.073),
		"polygon": PackedVector2Array([
			Vector2(-6.035, -1.888), Vector2(-5.720, -1.773), Vector2(-5.606, -1.659), Vector2(-5.548, -1.344), Vector2(-4.576, -1.516),
			Vector2(-4.547, -1.516), Vector2(-4.776, -1.344), Vector2(-4.805, -1.201), Vector2(-5.034, -1.201), Vector2(-5.405, -0.772),
			Vector2(-5.863, -0.458), Vector2(-5.892, -0.229), Vector2(-5.977, -0.143), Vector2(-6.063, -0.143), Vector2(-6.092, -0.343),
			Vector2(-6.178, -0.343), Vector2(-6.149, -0.458), Vector2(-6.835, -0.515), Vector2(-7.207, -0.343), Vector2(-7.207, -0.143),
			Vector2(-7.264, -0.143), Vector2(-7.407, -0.515), Vector2(-7.264, -0.744), Vector2(-7.036, -0.944), Vector2(-6.635, -1.087),
			Vector2(-6.321, -1.401), Vector2(-6.321, -1.630), Vector2(-6.092, -1.773),
		]),
		"frontier_mask": PackedByteArray([1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1]),
	}
	shapes["mexico"] = {
		"center": Vector2(-7.708, -0.357),
		"polygon": PackedVector2Array([
			Vector2(-7.407, -0.515), Vector2(-7.264, -0.143), Vector2(-7.322, -0.143), Vector2(-7.322, 0.086), Vector2(-7.264, 0.257),
			Vector2(-6.921, 0.286), Vector2(-6.864, 0.172), Vector2(-6.635, 0.143), Vector2(-6.635, 0.315), Vector2(-6.750, 0.515),
			Vector2(-6.464, 0.601), Vector2(-6.549, 0.801), Vector2(-6.521, 0.972), Vector2(-7.121, 0.458), Vector2(-7.665, 0.343),
			Vector2(-7.751, 0.143), Vector2(-7.894, 0.057), Vector2(-7.894, -0.172), Vector2(-8.122, -0.601), Vector2(-8.237, -0.543),
			Vector2(-8.237, -0.429), Vector2(-8.380, -0.429), Vector2(-8.408, -0.829), Vector2(-8.380, -0.887), Vector2(-8.237, -0.887),
			Vector2(-8.180, -0.801), Vector2(-7.979, -0.744), Vector2(-7.979, -0.686), Vector2(-7.922, -0.744), Vector2(-7.751, -0.715),
			Vector2(-7.550, -0.515),
		]),
		"frontier_mask": PackedByteArray([1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1]),
	}
	shapes["groenlandia"] = {
		"center": Vector2(-2.417, -4.619),
		"polygon": PackedVector2Array([
			Vector2(-1.287, -4.976), Vector2(-1.430, -4.891), Vector2(-1.602, -4.462), Vector2(-1.802, -4.433), Vector2(-1.773, -4.204),
			Vector2(-2.488, -4.004), Vector2(-2.860, -3.632), Vector2(-3.060, -3.747), Vector2(-3.117, -3.975), Vector2(-2.946, -4.347),
			Vector2(-3.032, -4.404), Vector2(-3.060, -4.719), Vector2(-3.346, -4.891), Vector2(-3.346, -5.091), Vector2(-3.175, -5.091),
			Vector2(-2.974, -5.262), Vector2(-2.660, -5.205), Vector2(-1.830, -5.262), Vector2(-1.602, -5.205), Vector2(-1.516, -5.062),
			Vector2(-1.344, -5.062),
		]),
		"frontier_mask": PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
	}

	# =========================================================================
	# AMÉRICA DO SUL (4) — Alta definição fiel à referência
	# =========================================================================
	shapes["colombia"] = {
		"center": Vector2(-5.640, 1.330),
		"polygon": PackedVector2Array([
			Vector2(-4.075, 1.445), Vector2(-4.125, 1.445), Vector2(-4.255, 1.595), Vector2(-4.385, 1.555), Vector2(-4.715, 1.645),
			Vector2(-4.865, 1.525), Vector2(-4.835, 1.395), Vector2(-5.045, 1.445), Vector2(-5.005, 1.535), Vector2(-5.175, 1.665),
			Vector2(-5.285, 1.655), Vector2(-5.425, 1.545), Vector2(-5.525, 1.655), Vector2(-5.465, 1.765), Vector2(-5.525, 1.875),
			Vector2(-5.585, 1.965), Vector2(-5.655, 1.925), Vector2(-5.655, 1.845), Vector2(-5.815, 1.805), Vector2(-5.915, 1.675),
			Vector2(-6.095, 1.655), Vector2(-6.215, 1.555), Vector2(-6.035, 1.345), Vector2(-6.035, 1.205), Vector2(-5.955, 1.085),
			Vector2(-5.745, 0.955), Vector2(-5.575, 0.915), Vector2(-5.035, 0.935), Vector2(-4.825, 1.085), Vector2(-4.845, 1.135),
			Vector2(-4.495, 1.385), Vector2(-4.285, 1.365), Vector2(-4.195, 1.425), Vector2(-4.085, 1.405),
		]),
		"frontier_mask": PackedByteArray([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
	}
	shapes["brasil"] = {
		"center": Vector2(-4.200, 2.390),
		"polygon": PackedVector2Array([
			Vector2(-4.075, 1.445), Vector2(-4.095, 1.635), Vector2(-3.915, 1.785), Vector2(-3.324, 1.955), Vector2(-2.984, 2.105),
			Vector2(-2.974, 2.165), Vector2(-3.004, 2.335), Vector2(-3.374, 2.575), Vector2(-3.324, 2.716), Vector2(-3.414, 3.056),
			Vector2(-3.524, 3.176), Vector2(-3.705, 3.176), Vector2(-4.035, 3.316), Vector2(-4.075, 3.546), Vector2(-4.285, 3.836),
			Vector2(-4.565, 3.646), Vector2(-4.405, 3.516), Vector2(-4.435, 3.416), Vector2(-4.365, 3.396), Vector2(-4.365, 3.336),
			Vector2(-4.545, 3.096), Vector2(-4.665, 3.086), Vector2(-4.725, 2.946), Vector2(-4.675, 2.876), Vector2(-4.715, 2.726),
			Vector2(-4.845, 2.686), Vector2(-4.905, 2.555), Vector2(-5.205, 2.455), Vector2(-5.265, 2.295), Vector2(-5.785, 2.255),
			Vector2(-5.885, 2.175), Vector2(-5.835, 2.035), Vector2(-5.655, 1.925), Vector2(-5.585, 1.965), Vector2(-5.525, 1.875),
			Vector2(-5.465, 1.765), Vector2(-5.525, 1.655), Vector2(-5.425, 1.545), Vector2(-5.285, 1.655), Vector2(-5.175, 1.665),
			Vector2(-5.005, 1.535), Vector2(-5.045, 1.445), Vector2(-4.835, 1.395), Vector2(-4.865, 1.525), Vector2(-4.715, 1.645),
			Vector2(-4.385, 1.555), Vector2(-4.255, 1.595), Vector2(-4.125, 1.445),
		]),
		"frontier_mask": PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]),
	}
	shapes["chile"] = {
		"center": Vector2(-5.380, 2.701),
		"polygon": PackedVector2Array([
			Vector2(-6.215, 1.555), Vector2(-6.095, 1.655), Vector2(-5.915, 1.675), Vector2(-5.815, 1.805), Vector2(-5.655, 1.845),
			Vector2(-5.655, 1.925), Vector2(-5.835, 2.035), Vector2(-5.885, 2.175), Vector2(-5.785, 2.255), Vector2(-5.265, 2.295),
			Vector2(-5.205, 2.455), Vector2(-4.905, 2.555), Vector2(-4.845, 2.686), Vector2(-4.715, 2.726), Vector2(-4.675, 2.876),
			Vector2(-4.725, 2.946), Vector2(-4.945, 2.976), Vector2(-5.065, 3.146), Vector2(-5.205, 3.126), Vector2(-5.265, 3.066),
			Vector2(-5.365, 3.196), Vector2(-5.435, 3.196), Vector2(-5.515, 3.276), Vector2(-5.585, 3.756), Vector2(-5.505, 3.976),
			Vector2(-5.595, 4.226), Vector2(-5.535, 4.486), Vector2(-5.555, 4.546), Vector2(-5.445, 4.846), Vector2(-5.485, 4.916),
			Vector2(-5.505, 5.166), Vector2(-5.375, 5.336), Vector2(-5.265, 5.286), Vector2(-5.225, 5.316), Vector2(-5.245, 5.376),
			Vector2(-5.135, 5.426), Vector2(-5.035, 5.546), Vector2(-5.145, 5.556), Vector2(-5.405, 5.456), Vector2(-5.525, 5.396),
			Vector2(-5.665, 5.246), Vector2(-5.605, 4.946), Vector2(-5.705, 4.876), Vector2(-5.625, 4.826), Vector2(-5.595, 4.506),
			Vector2(-5.695, 4.456), Vector2(-5.715, 4.396), Vector2(-5.755, 3.486), Vector2(-5.745, 3.256), Vector2(-5.625, 2.866),
			Vector2(-6.085, 2.585), Vector2(-6.435, 1.965), Vector2(-6.435, 1.915), Vector2(-6.315, 1.825), Vector2(-6.345, 1.655),
		]),
		"frontier_mask": PackedByteArray([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
	}
	shapes["argentina"] = {
		"center": Vector2(-5.050, 3.681),
		"polygon": PackedVector2Array([
			Vector2(-4.725, 2.946), Vector2(-4.665, 3.086), Vector2(-4.545, 3.096), Vector2(-4.365, 3.336), Vector2(-4.365, 3.396),
			Vector2(-4.435, 3.416), Vector2(-4.405, 3.516), Vector2(-4.565, 3.646), Vector2(-4.285, 3.836), Vector2(-4.495, 3.956),
			Vector2(-4.765, 3.916), Vector2(-4.615, 4.116), Vector2(-4.785, 4.266), Vector2(-4.955, 4.276), Vector2(-4.965, 4.426),
			Vector2(-5.115, 4.456), Vector2(-5.095, 4.626), Vector2(-5.215, 4.826), Vector2(-5.125, 4.976), Vector2(-5.325, 5.196),
			Vector2(-5.265, 5.286), Vector2(-5.375, 5.336), Vector2(-5.505, 5.166), Vector2(-5.485, 4.916), Vector2(-5.445, 4.846),
			Vector2(-5.555, 4.546), Vector2(-5.535, 4.486), Vector2(-5.595, 4.226), Vector2(-5.505, 3.976), Vector2(-5.585, 3.756),
			Vector2(-5.515, 3.276), Vector2(-5.435, 3.196), Vector2(-5.365, 3.196), Vector2(-5.265, 3.066), Vector2(-5.205, 3.126),
			Vector2(-5.065, 3.146), Vector2(-4.945, 2.976),
		]),
		"frontier_mask": PackedByteArray([1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]),
	}

	# =========================================================================
	# EUROPA (7)
	# =========================================================================
	shapes["islandia"] = {
		"center": Vector2(-1.444, -3.332),
		"polygon": PackedVector2Array([
			Vector2(-0.772, -3.318), Vector2(-1.430, -2.974), Vector2(-1.516, -3.060), Vector2(-1.830, -3.060), Vector2(-2.031, -3.146),
			Vector2(-2.174, -3.346), Vector2(-2.231, -3.604), Vector2(-1.973, -3.747), Vector2(-1.859, -3.747), Vector2(-1.687, -3.546),
			Vector2(-1.459, -3.661), Vector2(-1.287, -3.604), Vector2(-0.944, -3.661), Vector2(-0.772, -3.518),
		]),
		"frontier_mask": PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
	}
	shapes["inglaterra"] = {
		"center": Vector2(-1.673, -2.074),
		"polygon": PackedVector2Array([
			Vector2(-1.287, -2.660), Vector2(-1.173, -2.517), Vector2(-1.201, -2.345), Vector2(-1.115, -2.088), Vector2(-0.944, -1.888),
			Vector2(-1.001, -1.773), Vector2(-1.287, -1.659), Vector2(-1.773, -1.630), Vector2(-2.059, -1.802), Vector2(-2.116, -2.059),
			Vector2(-2.059, -2.402), Vector2(-1.945, -2.402), Vector2(-1.830, -2.545), Vector2(-1.602, -2.488), Vector2(-1.487, -2.631),
		]),
		"frontier_mask": PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
	}
	shapes["suecia"] = {
		"center": Vector2(-0.014, -2.531),
		"polygon": PackedVector2Array([
			Vector2(0.829, -3.060), Vector2(0.972, -2.631), Vector2(0.972, -2.431), Vector2(0.629, -2.174), Vector2(0.629, -2.317),
			Vector2(0.429, -2.345), Vector2(0.486, -2.631), Vector2(0.572, -2.688), Vector2(0.286, -2.603), Vector2(0.315, -2.317),
			Vector2(0.143, -2.088), Vector2(0.029, -2.088), Vector2(-0.200, -2.345), Vector2(-0.515, -2.345), Vector2(-0.515, -2.488),
			Vector2(-0.458, -2.603), Vector2(-0.229, -2.746), Vector2(-0.086, -2.746), Vector2(0.143, -3.032), Vector2(0.257, -3.003),
			Vector2(0.429, -3.175), Vector2(0.772, -3.203),
		]),
		"frontier_mask": PackedByteArray([1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
	}
	shapes["alemanha"] = {
		"center": Vector2(-0.357, -1.730),
		"polygon": PackedVector2Array([
			Vector2(0.000, -1.716), Vector2(-0.172, -1.373), Vector2(-0.257, -1.316), Vector2(-0.257, -1.144), Vector2(-0.458, -1.230),
			Vector2(-0.658, -1.459), Vector2(-0.744, -1.459), Vector2(-0.572, -1.630), Vector2(-0.629, -1.716), Vector2(-0.572, -2.145),
			Vector2(-0.429, -2.145), Vector2(-0.400, -2.031),
		]),
		"frontier_mask": PackedByteArray([1, 0, 0, 1, 1, 1, 0, 0, 0, 0, 0, 0]),
	}
	shapes["franca"] = {
		"center": Vector2(-0.929, -1.101),
		"polygon": PackedVector2Array([
			Vector2(-0.744, -1.459), Vector2(-0.658, -1.459), Vector2(-0.458, -1.230), Vector2(-0.257, -1.144), Vector2(-0.257, -0.972),
			Vector2(-0.114, -0.858), Vector2(-0.143, -0.715), Vector2(0.000, -0.515), Vector2(-0.086, -0.515), Vector2(-0.515, -0.887),
			Vector2(-0.629, -0.801), Vector2(-0.658, -0.915), Vector2(-0.829, -0.915), Vector2(-1.258, -0.543), Vector2(-1.573, -0.543),
			Vector2(-1.687, -0.629), Vector2(-1.630, -0.915), Vector2(-1.316, -1.173), Vector2(-1.201, -1.173), Vector2(-1.173, -1.373),
		]),
		"frontier_mask": PackedByteArray([1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
	}
	shapes["polonia"] = {
		"center": Vector2(0.243, -1.216),
		"polygon": PackedVector2Array([
			Vector2(0.372, -1.773), Vector2(0.486, -1.773), Vector2(0.572, -1.630), Vector2(0.572, -1.258), Vector2(0.858, -1.173),
			Vector2(0.887, -1.058), Vector2(0.744, -0.772), Vector2(0.343, -0.658), Vector2(-0.143, -1.144), Vector2(-0.086, -1.373),
			Vector2(-0.172, -1.373), Vector2(0.000, -1.716),
		]),
		"frontier_mask": PackedByteArray([1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 1, 0]),
	}
	shapes["moscou"] = {
		"center": Vector2(1.187, -1.845),
		"polygon": PackedVector2Array([
			Vector2(0.829, -3.060), Vector2(1.459, -3.003), Vector2(1.487, -2.917), Vector2(1.773, -3.032), Vector2(1.802, -2.746),
			Vector2(1.916, -2.688), Vector2(1.888, -2.402), Vector2(1.973, -2.374), Vector2(1.973, -1.687), Vector2(1.859, -1.602),
			Vector2(1.888, -0.972), Vector2(1.401, -0.972), Vector2(1.201, -1.030), Vector2(1.173, -1.115), Vector2(0.887, -1.058),
			Vector2(0.858, -1.173), Vector2(0.572, -1.258), Vector2(0.572, -1.630), Vector2(0.486, -1.773), Vector2(0.372, -1.773),
			Vector2(0.601, -2.031), Vector2(0.629, -2.174), Vector2(0.972, -2.431), Vector2(0.972, -2.631),
		]),
		"frontier_mask": PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 0, 0, 1, 1, 1]),
	}

	# =========================================================================
	# ÁFRICA (6)
	# =========================================================================
	shapes["argelia"] = {
		"center": Vector2(-1.130, 0.929),
		"polygon": PackedVector2Array([
			Vector2(-0.286, 0.172), Vector2(-0.429, 0.315), Vector2(-0.429, 0.629), Vector2(-0.229, 0.801), Vector2(-0.029, 0.858),
			Vector2(-0.200, 1.287), Vector2(-0.114, 2.088), Vector2(-0.515, 2.116), Vector2(-0.572, 2.174), Vector2(-0.572, 1.973),
			Vector2(-0.658, 1.888), Vector2(-1.916, 1.973), Vector2(-2.145, 1.859), Vector2(-2.460, 1.516), Vector2(-2.488, 1.030),
			Vector2(-2.259, 0.658), Vector2(-1.630, 0.057), Vector2(-0.458, -0.114), Vector2(-0.458, 0.086), Vector2(-0.286, 0.114),
		]),
		"frontier_mask": PackedByteArray([1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
	}
	shapes["egito"] = {
		"center": Vector2(0.415, 0.558),
		"polygon": PackedVector2Array([
			Vector2(-0.286, 0.172), Vector2(0.114, 0.257), Vector2(0.315, 0.172), Vector2(0.772, 0.257), Vector2(1.115, 0.229),
			Vector2(1.144, 0.458), Vector2(1.373, 0.658), Vector2(1.373, 0.744), Vector2(1.316, 0.858), Vector2(0.686, 0.858),
			Vector2(0.601, 0.944), Vector2(0.400, 0.944), Vector2(0.114, 0.829), Vector2(-0.029, 0.858), Vector2(-0.229, 0.801),
			Vector2(-0.429, 0.629), Vector2(-0.429, 0.315),
		]),
		"frontier_mask": PackedByteArray([0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]),
	}
	shapes["sudao"] = {
		"center": Vector2(1.330, 1.587),
		"polygon": PackedVector2Array([
			Vector2(1.373, 0.744), Vector2(1.401, 0.887), Vector2(1.573, 0.944), Vector2(1.687, 1.201), Vector2(2.002, 1.373),
			Vector2(2.002, 1.487), Vector2(2.574, 1.487), Vector2(2.517, 1.745), Vector2(1.687, 2.460), Vector2(1.716, 2.860),
			Vector2(1.373, 2.917), Vector2(1.087, 2.746), Vector2(0.972, 2.603), Vector2(1.001, 2.002), Vector2(0.172, 1.973),
			Vector2(0.000, 2.031), Vector2(-0.029, 2.116), Vector2(-0.114, 2.088), Vector2(-0.200, 1.287), Vector2(-0.029, 0.858),
			Vector2(0.114, 0.829), Vector2(0.400, 0.944), Vector2(0.601, 0.944), Vector2(0.686, 0.858), Vector2(1.316, 0.858),
		]),
		"frontier_mask": PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]),
	}
	shapes["congo"] = {
		"center": Vector2(0.300, 2.646),
		"polygon": PackedVector2Array([
			Vector2(1.373, 2.917), Vector2(1.258, 3.032), Vector2(1.344, 3.175), Vector2(1.459, 3.175), Vector2(1.401, 3.260),
			Vector2(1.115, 3.146), Vector2(0.801, 3.203), Vector2(0.658, 3.346), Vector2(0.143, 3.346), Vector2(-0.400, 3.232),
			Vector2(-0.372, 2.545), Vector2(-0.601, 2.317), Vector2(-0.572, 2.174), Vector2(-0.515, 2.116), Vector2(-0.114, 2.088),
			Vector2(-0.029, 2.116), Vector2(0.000, 2.031), Vector2(0.172, 1.973), Vector2(1.001, 2.002), Vector2(0.972, 2.603),
			Vector2(1.087, 2.746),
		]),
		"frontier_mask": PackedByteArray([0, 0, 0, 0, 1, 1, 1, 1, 1, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1]),
	}
	shapes["africa_do_sul"] = {
		"center": Vector2(0.214, 3.847),
		"polygon": PackedVector2Array([
			Vector2(1.401, 3.260), Vector2(1.201, 3.461), Vector2(1.173, 3.718), Vector2(0.972, 3.861), Vector2(0.944, 4.033),
			Vector2(0.515, 4.347), Vector2(-0.057, 4.404), Vector2(-0.057, 4.233), Vector2(-0.172, 4.147), Vector2(-0.315, 3.775),
			Vector2(-0.315, 3.546), Vector2(-0.486, 3.318), Vector2(-0.400, 3.232), Vector2(0.143, 3.346), Vector2(0.658, 3.346),
			Vector2(0.801, 3.203), Vector2(1.115, 3.146),
		]),
		"frontier_mask": PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1]),
	}
	shapes["madagascar"] = {
		"center": Vector2(2.274, 3.189),
		"polygon": PackedVector2Array([
			Vector2(2.574, 2.860), Vector2(2.488, 3.260), Vector2(2.116, 3.575), Vector2(2.088, 3.804), Vector2(1.830, 3.832),
			Vector2(1.830, 3.604), Vector2(1.973, 3.518), Vector2(1.973, 3.232), Vector2(2.116, 2.974),
		]),
		"frontier_mask": PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0, 0]),
	}

	# =========================================================================
	# ÁSIA (12)
	# =========================================================================
	shapes["oriente_medio"] = {
		"center": Vector2(2.159, 0.157),
		"polygon": PackedVector2Array([
			Vector2(3.546, -0.887), Vector2(3.375, -0.572), Vector2(3.203, -0.429), Vector2(3.203, 0.029), Vector2(3.403, 0.315),
			Vector2(3.403, 0.486), Vector2(3.346, 0.486), Vector2(3.346, 0.372), Vector2(2.974, 0.343), Vector2(3.146, 0.629),
			Vector2(2.889, 0.915), Vector2(2.002, 1.201), Vector2(1.602, 0.458), Vector2(1.287, 0.143), Vector2(1.316, -0.257),
			Vector2(1.230, -0.343), Vector2(0.887, -0.372), Vector2(0.715, -0.515), Vector2(0.772, -0.629), Vector2(1.087, -0.744),
			Vector2(1.888, -0.801), Vector2(2.231, -0.686), Vector2(2.259, -0.601), Vector2(2.431, -0.658), Vector2(2.431, -0.572),
			Vector2(2.603, -0.515), Vector2(2.660, -0.744), Vector2(2.402, -0.744), Vector2(2.402, -0.801), Vector2(2.631, -0.829),
			Vector2(2.717, -1.030), Vector2(2.889, -1.115), Vector2(3.089, -1.087), Vector2(3.203, -1.001), Vector2(3.489, -1.001),
		]),
		"frontier_mask": PackedByteArray([1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1]),
	}
	shapes["aral"] = {
		"center": Vector2(3.589, -1.359),
		"polygon": PackedVector2Array([
			Vector2(2.031, -1.973), Vector2(2.431, -1.973), Vector2(2.488, -1.888), Vector2(2.889, -1.802), Vector2(3.432, -1.859),
			Vector2(4.004, -1.802), Vector2(4.233, -1.602), Vector2(4.633, -1.573), Vector2(4.805, -1.459), Vector2(4.347, -1.001),
			Vector2(4.090, -1.001), Vector2(3.890, -0.858), Vector2(3.546, -0.887), Vector2(3.489, -1.001), Vector2(3.203, -1.001),
			Vector2(3.089, -1.087), Vector2(2.889, -1.115), Vector2(2.717, -1.030), Vector2(2.631, -0.829), Vector2(2.402, -0.801),
			Vector2(2.488, -0.915), Vector2(2.402, -1.087), Vector2(2.488, -1.087), Vector2(2.517, -1.173), Vector2(2.259, -1.173),
			Vector2(2.088, -1.316), Vector2(2.059, -1.487), Vector2(2.174, -1.630), Vector2(2.174, -1.888),
		]),
		"frontier_mask": PackedByteArray([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
	}
	shapes["omsk"] = {
		"center": Vector2(2.588, -2.531),
		"polygon": PackedVector2Array([
			Vector2(2.746, -3.203), Vector2(2.889, -2.946), Vector2(3.117, -2.717), Vector2(3.203, -2.488), Vector2(3.975, -2.345),
			Vector2(4.261, -2.116), Vector2(4.519, -2.116), Vector2(5.177, -1.830), Vector2(5.577, -1.773), Vector2(5.577, -1.745),
			Vector2(5.577, -1.659), Vector2(5.434, -1.573), Vector2(5.119, -1.573), Vector2(5.034, -1.401), Vector2(4.805, -1.459),
			Vector2(4.633, -1.573), Vector2(4.233, -1.602), Vector2(4.004, -1.802), Vector2(3.432, -1.859), Vector2(2.889, -1.802),
			Vector2(2.488, -1.888), Vector2(2.431, -1.973), Vector2(2.031, -1.973), Vector2(2.031, -2.031), Vector2(2.145, -2.031),
			Vector2(2.174, -2.145), Vector2(2.174, -2.402), Vector2(2.031, -2.488), Vector2(2.088, -2.603), Vector2(2.002, -2.803),
			Vector2(2.031, -3.003), Vector2(2.202, -3.089), Vector2(2.545, -3.089),
		]),
		"frontier_mask": PackedByteArray([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
	}
	shapes["dudinka"] = {
		"center": Vector2(3.446, -3.046),
		"polygon": PackedVector2Array([
			Vector2(3.775, -3.661), Vector2(3.861, -3.661), Vector2(3.861, -3.604), Vector2(4.118, -3.461), Vector2(4.090, -3.346),
			Vector2(3.890, -3.260), Vector2(4.090, -3.003), Vector2(4.776, -2.746), Vector2(5.034, -2.460), Vector2(5.119, -2.460),
			Vector2(5.177, -2.345), Vector2(5.606, -2.031), Vector2(5.577, -1.773), Vector2(5.177, -1.830), Vector2(4.519, -2.116),
			Vector2(4.261, -2.116), Vector2(3.975, -2.345), Vector2(3.203, -2.488), Vector2(3.117, -2.717), Vector2(2.889, -2.946),
			Vector2(2.746, -3.203), Vector2(2.946, -3.146), Vector2(3.032, -3.232), Vector2(3.032, -3.546), Vector2(3.318, -3.518),
			Vector2(3.403, -3.604), Vector2(3.804, -3.546),
		]),
		"frontier_mask": PackedByteArray([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0]),
	}
	shapes["siberia"] = {
		"center": Vector2(4.905, -3.389),
		"polygon": PackedVector2Array([
			Vector2(5.377, -4.290), Vector2(5.348, -4.204), Vector2(5.148, -4.090), Vector2(5.148, -3.918), Vector2(5.348, -3.747),
			Vector2(5.806, -3.661), Vector2(5.949, -3.489), Vector2(6.063, -3.489), Vector2(6.292, -3.232), Vector2(6.464, -3.232),
			Vector2(6.807, -2.860), Vector2(7.064, -2.774), Vector2(7.036, -2.603), Vector2(6.750, -2.603), Vector2(6.635, -2.746),
			Vector2(6.464, -2.803), Vector2(6.292, -2.746), Vector2(6.006, -2.774), Vector2(5.291, -2.717), Vector2(5.119, -2.460),
			Vector2(5.034, -2.460), Vector2(4.776, -2.746), Vector2(4.090, -3.003), Vector2(3.890, -3.260), Vector2(4.090, -3.346),
			Vector2(4.118, -3.461), Vector2(3.861, -3.604), Vector2(3.861, -3.661), Vector2(3.775, -3.661), Vector2(3.747, -3.775),
			Vector2(3.890, -3.918), Vector2(4.605, -4.233), Vector2(4.748, -4.433), Vector2(4.862, -4.376), Vector2(5.262, -4.404),
		]),
		"frontier_mask": PackedByteArray([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0]),
	}
	shapes["vladivostok"] = {
		"center": Vector2(7.508, -3.361),
		"polygon": PackedVector2Array([
			Vector2(8.065, -1.115), Vector2(7.979, -1.173), Vector2(8.008, -1.630), Vector2(7.579, -1.716), Vector2(7.293, -2.031),
			Vector2(7.236, -2.345), Vector2(7.093, -2.460), Vector2(7.036, -2.603), Vector2(7.064, -2.774), Vector2(6.807, -2.860),
			Vector2(6.464, -3.232), Vector2(6.292, -3.232), Vector2(6.063, -3.489), Vector2(5.949, -3.489), Vector2(5.806, -3.661),
			Vector2(5.348, -3.747), Vector2(5.148, -3.918), Vector2(5.148, -4.090), Vector2(5.348, -4.204), Vector2(5.377, -4.290),
			Vector2(5.434, -4.204), Vector2(5.606, -4.176), Vector2(6.206, -4.261), Vector2(6.321, -4.233), Vector2(6.321, -4.118),
			Vector2(6.406, -4.061), Vector2(6.635, -4.061), Vector2(6.664, -4.147), Vector2(7.064, -4.176), Vector2(7.093, -4.376),
			Vector2(8.065, -4.347), Vector2(8.151, -4.433), Vector2(8.408, -4.433), Vector2(8.466, -4.347), Vector2(9.095, -4.376),
			Vector2(9.152, -4.547), Vector2(9.552, -4.605), Vector2(9.953, -4.490), Vector2(10.267, -4.290), Vector2(10.267, -4.147),
			Vector2(10.124, -4.147), Vector2(9.981, -4.004), Vector2(10.039, -3.890), Vector2(10.124, -3.890), Vector2(10.153, -3.718),
			Vector2(9.838, -3.489), Vector2(9.781, -3.260), Vector2(9.581, -3.232), Vector2(9.610, -2.603), Vector2(9.467, -2.288),
			Vector2(9.324, -2.288), Vector2(9.066, -2.631), Vector2(9.066, -2.860), Vector2(9.324, -3.203), Vector2(9.295, -3.318),
			Vector2(8.895, -3.289), Vector2(8.809, -3.146), Vector2(8.866, -3.003), Vector2(8.723, -2.889), Vector2(8.380, -2.946),
			Vector2(8.065, -2.860), Vector2(7.865, -2.288), Vector2(8.180, -2.259), Vector2(8.466, -1.830), Vector2(8.323, -1.287),
		]),
		"frontier_mask": PackedByteArray([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
	}
	shapes["tchita"] = {
		"center": Vector2(6.421, -2.216),
		"polygon": PackedVector2Array([
			Vector2(7.036, -2.603), Vector2(7.093, -2.460), Vector2(7.236, -2.345), Vector2(7.293, -2.031), Vector2(7.064, -1.973),
			Vector2(6.978, -1.773), Vector2(6.807, -1.659), Vector2(5.834, -1.630), Vector2(5.691, -1.745), Vector2(5.577, -1.745),
			Vector2(5.577, -1.773), Vector2(5.606, -2.031), Vector2(5.177, -2.345), Vector2(5.119, -2.460), Vector2(5.291, -2.717),
			Vector2(6.006, -2.774), Vector2(6.292, -2.746), Vector2(6.464, -2.803), Vector2(6.635, -2.746), Vector2(6.750, -2.603),
		]),
		"frontier_mask": PackedByteArray([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]),
	}
	shapes["mongolia"] = {
		"center": Vector2(5.649, -1.359),
		"polygon": PackedVector2Array([
			Vector2(5.577, -1.745), Vector2(5.691, -1.745), Vector2(5.834, -1.630), Vector2(6.807, -1.659), Vector2(6.893, -1.373),
			Vector2(6.521, -1.030), Vector2(6.263, -0.972), Vector2(5.634, -0.972), Vector2(5.491, -1.115), Vector2(5.205, -1.144),
			Vector2(5.034, -1.401), Vector2(5.119, -1.573), Vector2(5.434, -1.573), Vector2(5.577, -1.659),
		]),
		"frontier_mask": PackedByteArray([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]),
	}
	shapes["china"] = {
		"center": Vector2(6.678, -0.329),
		"polygon": PackedVector2Array([
			Vector2(7.293, -2.031), Vector2(7.579, -1.716), Vector2(8.008, -1.630), Vector2(7.979, -1.173), Vector2(8.065, -1.115),
			Vector2(7.894, -0.972), Vector2(7.951, -0.658), Vector2(7.608, -0.658), Vector2(7.436, -0.543), Vector2(7.636, -0.200),
			Vector2(7.636, 0.114), Vector2(7.550, 0.286), Vector2(6.978, 0.629), Vector2(6.750, 0.629), Vector2(6.635, 0.543),
			Vector2(6.149, 0.543), Vector2(5.977, 0.257), Vector2(5.892, 0.229), Vector2(5.806, 0.057), Vector2(5.119, 0.114),
			Vector2(4.891, 0.000), Vector2(4.662, 0.000), Vector2(4.576, -0.200), Vector2(4.204, -0.601), Vector2(3.890, -0.715),
			Vector2(3.890, -0.858), Vector2(4.090, -1.001), Vector2(4.347, -1.001), Vector2(4.805, -1.459), Vector2(5.034, -1.401),
			Vector2(5.205, -1.144), Vector2(5.491, -1.115), Vector2(5.634, -0.972), Vector2(6.263, -0.972), Vector2(6.521, -1.030),
			Vector2(6.893, -1.373), Vector2(6.807, -1.659), Vector2(6.978, -1.773), Vector2(7.064, -1.973),
		]),
		"frontier_mask": PackedByteArray([1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]),
	}
	shapes["india"] = {
		"center": Vector2(3.847, -0.129),
		"polygon": PackedVector2Array([
			Vector2(3.546, -0.887), Vector2(3.890, -0.858), Vector2(3.890, -0.715), Vector2(4.204, -0.601), Vector2(4.576, -0.200),
			Vector2(4.662, 0.000), Vector2(4.891, 0.000), Vector2(5.119, 0.114), Vector2(5.806, 0.057), Vector2(5.892, 0.229),
			Vector2(5.634, 0.629), Vector2(5.606, 0.858), Vector2(5.548, 0.858), Vector2(5.548, 0.686), Vector2(5.405, 0.629),
			Vector2(5.177, 0.686), Vector2(4.719, 1.115), Vector2(4.633, 1.487), Vector2(4.490, 1.516), Vector2(4.118, 0.686),
			Vector2(3.947, 0.658), Vector2(3.661, 0.343), Vector2(3.461, 0.343), Vector2(3.461, 0.486), Vector2(3.403, 0.486),
			Vector2(3.403, 0.315), Vector2(3.203, 0.029), Vector2(3.203, -0.429), Vector2(3.375, -0.572),
		]),
		"frontier_mask": PackedByteArray([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1]),
	}
	shapes["vietna"] = {
		"center": Vector2(6.306, 0.929),
		"polygon": PackedVector2Array([
			Vector2(5.892, 0.229), Vector2(5.977, 0.257), Vector2(6.149, 0.543), Vector2(6.635, 0.543), Vector2(6.750, 0.629),
			Vector2(6.750, 0.686), Vector2(6.635, 0.686), Vector2(6.635, 0.858), Vector2(6.864, 1.115), Vector2(6.807, 1.373),
			Vector2(6.635, 1.487), Vector2(6.464, 1.487), Vector2(6.378, 1.344), Vector2(6.235, 1.287), Vector2(6.149, 1.401),
			Vector2(6.349, 1.630), Vector2(6.406, 1.973), Vector2(6.235, 1.888), Vector2(6.149, 1.716), Vector2(5.977, 1.001),
			Vector2(5.777, 0.944), Vector2(5.720, 0.829), Vector2(5.606, 0.858), Vector2(5.634, 0.629),
		]),
		"frontier_mask": PackedByteArray([1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1]),
	}
	shapes["japao"] = {
		"center": Vector2(9.195, -0.272),
		"polygon": PackedVector2Array([
			Vector2(9.781, -1.201), Vector2(9.781, -1.058), Vector2(9.552, -0.686), Vector2(9.581, -0.143), Vector2(9.495, 0.057),
			Vector2(9.324, 0.057), Vector2(9.266, 0.143), Vector2(8.837, 0.143), Vector2(8.666, 0.372), Vector2(8.580, 0.372),
			Vector2(8.494, 0.200), Vector2(8.637, -0.143), Vector2(8.752, -0.172), Vector2(9.266, -0.686), Vector2(9.324, -1.258),
		]),
		"frontier_mask": PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
	}

	# =========================================================================
	# OCEANIA (4)
	# =========================================================================
	shapes["sumatra"] = {
		"center": Vector2(6.077, 2.932),
		"polygon": PackedVector2Array([
			Vector2(5.634, 2.431), Vector2(5.920, 2.603), Vector2(6.406, 2.688), Vector2(6.406, 2.974), Vector2(6.750, 3.260),
			Vector2(6.750, 3.346), Vector2(6.063, 3.375), Vector2(5.606, 2.688),
		]),
		"frontier_mask": PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0]),
	}
	shapes["borneu"] = {
		"center": Vector2(7.450, 2.588),
		"polygon": PackedVector2Array([
			Vector2(7.979, 3.089), Vector2(7.808, 3.089), Vector2(7.636, 2.889), Vector2(7.493, 2.946), Vector2(7.150, 2.889),
			Vector2(7.064, 2.460), Vector2(7.322, 2.402), Vector2(7.636, 2.059), Vector2(7.722, 2.059), Vector2(7.751, 2.545),
			Vector2(7.865, 2.545), Vector2(7.922, 2.431), Vector2(8.037, 2.431), Vector2(8.037, 2.488), Vector2(8.237, 2.431),
		]),
		"frontier_mask": PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
	}
	shapes["nova_guine"] = {
		"center": Vector2(9.166, 2.731),
		"polygon": PackedVector2Array([
			Vector2(9.924, 3.232), Vector2(9.724, 3.289), Vector2(9.467, 3.032), Vector2(9.095, 3.003), Vector2(9.095, 2.917),
			Vector2(8.866, 2.717), Vector2(8.637, 2.660), Vector2(8.580, 2.402), Vector2(8.780, 2.345), Vector2(8.809, 2.460),
			Vector2(9.238, 2.460), Vector2(9.667, 2.717), Vector2(9.753, 3.003), Vector2(9.924, 3.146),
		]),
		"frontier_mask": PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
	}
	shapes["australia"] = {
		"center": Vector2(8.280, 4.247),
		"polygon": PackedVector2Array([
			Vector2(9.152, 3.632), Vector2(9.066, 3.890), Vector2(9.209, 4.004), Vector2(9.181, 4.490), Vector2(8.580, 5.034),
			Vector2(8.094, 5.062), Vector2(7.979, 4.976), Vector2(7.979, 4.662), Vector2(7.751, 4.662), Vector2(7.665, 4.547),
			Vector2(6.664, 4.633), Vector2(6.807, 4.433), Vector2(6.807, 4.147), Vector2(6.893, 4.033), Vector2(7.093, 3.890),
			Vector2(7.465, 3.890), Vector2(7.608, 3.661), Vector2(8.122, 3.632), Vector2(8.122, 3.575), Vector2(8.237, 3.575),
			Vector2(8.237, 3.461), Vector2(8.637, 3.489), Vector2(8.637, 3.604), Vector2(8.494, 3.632), Vector2(8.494, 3.718),
			Vector2(8.580, 3.747), Vector2(8.752, 3.604), Vector2(8.752, 3.489), Vector2(9.009, 3.489),
		]),
		"frontier_mask": PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
	}

	return shapes

static func sample_elevation(_p: Vector2) -> float:
	return 0.09

static func sample_biome_color(_p: Vector2, _elev: float) -> Color:
	return Color.WHITE
