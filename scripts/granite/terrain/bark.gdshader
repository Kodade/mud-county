shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 trunk;

void vertex() {
	trunk = VERTEX;
}

void fragment() {
	vec2 uv = vec2(atan(trunk.z,trunk.x) / 6.2831853, trunk.y * 0.16);
	float plate = texture(grain,uv).r;
	float flakes = texture(grain,uv * vec2(4.0,7.0)).r;
	float cleft = smoothstep(0.32,0.53,plate + (flakes - 0.5) * 0.31);
	ALBEDO = COLOR.rgb * (0.34 + 0.51 * cleft + 0.35 * flakes)
		* (0.58 + 0.42 * smoothstep(0.4,2.3,trunk.y));
	ROUGHNESS = 0.96;
	SPECULAR = 0.13;
}
