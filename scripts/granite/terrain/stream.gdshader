shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 river;

void vertex() {
	river = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}

void fragment() {
	vec2 drift = river - vec2(TIME * 0.51,0.0);
	vec2 a = drift * vec2(0.12,0.34);
	vec2 b = (drift + vec2(TIME * 0.17,0.09 * sin(river.x))) * vec2(0.43,0.25);
	float wave = texture(grain,a).r * 0.62 + texture(grain,b).r * 0.38;
	vec2 slope = vec2(texture(grain,a+0.24).r,texture(grain,b-0.31).r) - 0.5;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(slope.x,0.0,slope.y) * 0.49);
	float glint = pow(1.0 - clamp(dot(NORMAL,VIEW),0.0,1.0),3.0);
	float foam = smoothstep(0.73,0.86,wave);
	ALBEDO = mix(vec3(0.065,0.22,0.20),vec3(0.54,0.69,0.75),glint) + foam * 0.56;
	ROUGHNESS = 0.12 + 0.21 * wave;
	ALPHA = clamp(0.31 + glint * 0.54 + 0.34 * foam,0.0,0.94);
}
