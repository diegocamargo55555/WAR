shader_type spatial;
render_mode specular_disabled;

uniform vec4 owner_color : source_color = vec4(0.84, 0.14, 0.22, 1.0);
uniform vec4 continent_color : source_color = vec4(0.95, 0.44, 0.14, 1.0);
uniform float continent_mode = 0.0;
uniform vec4 highlight_color : source_color = vec4(1.0, 0.90, 0.40, 1.0);
uniform float highlight_strength = 0.0;
uniform float hover_strength = 0.0;

void fragment() {
	vec3 base_col = mix(owner_color.rgb, continent_color.rgb, continent_mode);

	// Sem brilho especular branco para manter cores profundas e fiéis (vermelho vivo, ciano, roxo, grafite)
	vec3 col = base_col;
	col = mix(col, col * 1.18 + vec3(0.05, 0.05, 0.05), hover_strength);
	col = mix(col, highlight_color.rgb, highlight_strength * 0.34);

	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
	ROUGHNESS = 0.95;
	METALLIC = 0.0;

	vec3 em = highlight_color.rgb * highlight_strength * 0.26;
	em += base_col * hover_strength * 0.14;
	EMISSION = em;
}
