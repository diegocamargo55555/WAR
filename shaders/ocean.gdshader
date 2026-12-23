shader_type spatial;
render_mode specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.055, 0.125, 0.215, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.095, 0.215, 0.345, 1.0);
uniform vec4 grid_color : source_color = vec4(0.24, 0.44, 0.62, 1.0);
uniform float grid_strength = 0.14;
uniform float wave_speed = 0.35;

void fragment() {
	vec2 uv = UV;
	float t = TIME * wave_speed;

	// Gradiente suave do centro (mais claro) para as bordas (mais profundo)
	float dist = length((uv - vec2(0.5)) * vec2(1.45, 1.15));
	float vig = clamp(1.0 - dist * 0.65, 0.0, 1.0);

	// Ondas estilizadas sutis
	float w1 = sin(uv.x * 28.0 + t * 1.4 + sin(uv.y * 14.0 - t * 0.7)) * 0.5 + 0.5;
	float w2 = cos(uv.y * 22.0 - t * 1.1 + uv.x * 10.0) * 0.5 + 0.5;
	float wave = (w1 * 0.55 + w2 * 0.45);

	vec3 col = mix(deep_color.rgb, shallow_color.rgb, vig * 0.75 + wave * 0.25);

	// Grade náutica cartográfica sutil (latitude / longitude)
	vec2 grid_uv = uv * vec2(24.0, 13.0);
	vec2 g = abs(fract(grid_uv - 0.5) - 0.5) / fwidth(grid_uv);
	float line = 1.0 - min(min(g.x, g.y), 1.0);
	col = mix(col, grid_color.rgb, line * grid_strength * (0.55 + 0.45 * vig));

	// Linha do Equador levemente destacada
	float eq = 1.0 - smoothstep(0.0, 0.004, abs(uv.y - 0.54));
	col = mix(col, vec3(0.75, 0.65, 0.38), eq * 0.18);

	ALBEDO = col;
	ROUGHNESS = 0.38 - wave * 0.08;
	METALLIC = 0.08;
}
