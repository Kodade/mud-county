shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 position;
varying vec3 slope;

void vertex() {
	position = VERTEX;
	slope = NORMAL;
}

void fragment() {
	// Bake aerial perspective by range so the far crest keeps its blue shadows.
	float distance_band = COLOR.r;
	vec2 uv = position.xz + position.y * vec2(0.38, -0.72);
	float granite = texture(grain, uv * 0.0023).r;
	float stand = texture(grain, uv * 0.019).r;
	float sun = smoothstep(-0.17, 0.94, dot(normalize(slope), vec3(-0.70,0.56,0.44)));
	float cliff = smoothstep(0.20,0.58, distance_band * 0.52 + COLOR.g * 0.37
		- slope.y * 0.27 + (granite - 0.5) * 0.87);
	vec3 stone = mix(vec3(0.20,0.26,0.32), vec3(0.72,0.68,0.59), sun);
	vec3 canopy = mix(vec3(0.078,0.16,0.156), vec3(0.30,0.37,0.25), sun);
	vec3 face = mix(canopy, stone, cliff) * (0.74 + granite * 0.36 + stand * 0.16);
	if (COLOR.b > 0.5) {
		face = canopy * (0.47 + COLOR.g * 0.48 + stand * 0.23);
	}
	float mist = 0.23 + distance_band * 0.54 + 0.18 * (1.0 - smoothstep(-25.0, 64.0, position.y));
	ALBEDO = mix(face, vec3(0.60,0.72,0.83), mist);
}
