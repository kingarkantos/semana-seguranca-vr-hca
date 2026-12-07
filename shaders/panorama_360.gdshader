shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, fog_disabled;

uniform sampler2D panorama_tex : source_color, filter_linear, repeat_enable;
uniform float brightness : hint_range(0.1, 1.4) = 1.0;
uniform vec3 tint_color : source_color = vec3(1.0, 1.0, 1.0);

varying vec3 v_local_pos;

void vertex() {
	v_local_pos = VERTEX;
}

void fragment() {
	vec3 d = normalize(v_local_pos);
	float yaw = atan(d.x, -d.z);
	float pitch = asin(clamp(d.y, -1.0, 1.0));
	float u = (yaw / (2.0 * PI)) + 0.5;
	float v = 0.5 - (pitch / PI);
	vec3 col = textureLod(panorama_tex, vec2(u, v), 0.0).rgb;
	ALBEDO = col * brightness * tint_color;
}
