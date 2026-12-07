shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform vec4 bg_color : source_color = vec4(1.0, 1.0, 1.0, 0.97);
uniform vec4 border_color : source_color = vec4(0.08, 0.51, 0.23, 1.0);
uniform vec2 rect_size = vec2(1.0, 0.5);
uniform float corner_radius = 0.04;
uniform float border_width = 0.008;

void fragment() {
	vec2 half_sz = rect_size * 0.5;
	vec2 p = (UV - vec2(0.5)) * rect_size;
	float r = min(corner_radius, min(half_sz.x, half_sz.y) - 0.001);
	vec2 q = abs(p) - (half_sz - vec2(r));
	float dist = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;

	float aa = 0.003;
	float outer_mask = 1.0 - smoothstep(-aa, aa, dist);
	if (outer_mask <= 0.01) {
		discard;
	}

	float inner_mask = 1.0 - smoothstep(-border_width - aa, -border_width + aa, dist);
	vec4 col = mix(border_color, bg_color, inner_mask);
	ALBEDO = col.rgb;
	ALPHA = col.a * outer_mask;
}
