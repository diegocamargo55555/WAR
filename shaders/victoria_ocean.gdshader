shader_type spatial;
render_mode specular_disabled;

uniform sampler2D coast_sdf : filter_linear, repeat_disable;
uniform vec4 abyss_color : source_color = vec4(0.018, 0.025, 0.105, 1.0);
uniform vec4 mid_ocean_color : source_color = vec4(0.028, 0.048, 0.155, 1.0);
uniform vec4 sweep_color : source_color = vec4(0.032, 0.165, 0.265, 1.0);
uniform vec4 contour_color : source_color = vec4(0.055, 0.115, 0.285, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p *= 2.04;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * 0.08;

	// Oceano noturno limpo SEM halo branco nas costas (idêntico à referência!)
	float diag = 1.0 - smoothstep(0.0, 0.44, abs((uv.x * 1.12 - uv.y * 0.85) - 0.14));
	vec3 col = mix(abyss_color.rgb, mid_ocean_color.rgb, 0.35 + 0.65 * diag);
	col = mix(col, sweep_color.rgb, diag * 0.26);

	// Curvas topográficas escuras sutis no mar
	float topo = fbm(uv * vec2(4.6, 2.5) + vec2(t * 0.08, -t * 0.06));
	float lines = abs(fract(topo * 8.5) - 0.5);
	float contour = 1.0 - smoothstep(0.014, 0.042, lines);
	col = mix(col, contour_color.rgb, contour * 0.32);

	// Leve sombra costeira escura sob a borda da terra (dá profundidade 3D limpa sem halo claro)
	float dist = texture(coast_sdf, uv).r;
	float shore_shadow = 1.0 - smoothstep(0.0, 0.06, dist);
	col *= mix(1.0, 0.62, shore_shadow);

	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
	ROUGHNESS = 0.95;
	METALLIC = 0.0;
}
