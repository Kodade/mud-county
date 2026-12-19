shader_type sky;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

void sky() {
	float altitude = max(EYEDIR.y, 0.0);
	vec2 uv = EYEDIR.xz / (altitude + 0.06) * vec2(0.051,0.18);
	float plume = texture(grain, uv * 0.34).r;
	uv.y += plume * 0.09;
	float threads = texture(grain,uv).r * 0.68 + texture(grain,uv * 3.7).r * 0.32;
	float veil = smoothstep(0.48,0.78,plume * 0.56 + threads * 0.44);
	vec3 blue = mix(vec3(0.79,0.84,0.86),vec3(0.19,0.40,0.64), pow(altitude,0.51));
	COLOR = mix(blue,vec3(0.98,0.94,0.87),veil * smoothstep(0.04,0.22,altitude) * 0.84);
}
