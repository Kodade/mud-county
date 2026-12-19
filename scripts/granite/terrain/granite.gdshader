shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool trail = false;
varying vec3 p;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float field(vec2 uv) {
	return texture(grain, uv).r;
}

void fragment() {
	vec2 uv = p.xz + p.y * vec2(0.43, -0.8);
	float broad = field(uv * 0.041);
	float chips = field(uv * 0.54);
	float grit = field(uv * 3.1);
	float detail = chips * 0.35 + grit * 0.65;
	// Broken joints cross the grain at two scales. Fade hairlines before they alias.
	float fissure = abs(field(uv * 0.068 + chips * 0.004) - 0.49);
	float width = max(fwidth(fissure), 0.006);
	float joint = (1.0 - smoothstep(0.0, width * 1.7, fissure)) * 0.006 / width;
	vec3 rock = mix(vec3(0.23,0.245,0.25), vec3(0.64,0.59,0.52), broad);
	rock *= 0.55 + detail * 0.76 + 0.1 * smoothstep(0.7,0.82,grit);
	rock *= 1.0 - 0.58 * joint - 0.23 * smoothstep(0.65,0.77,broad + chips * 0.08);
	float wet = (1.0 - smoothstep(0.02,0.36,p.y + chips * 0.12)) * (1.0 - smoothstep(4.0,6.0,abs(p.z+26.0)));
	vec3 base = rock;
	if (trail) {
		float d = -p.z;
		float x = abs(p.x - 0.17 * sin(d * 0.35) + (chips - 0.5) * 0.18);
		float track = 1.0 - smoothstep(0.12,0.32,abs(x-0.91));
		float mud = smoothstep(40.0,42.0,d+broad) * (1.0-smoothstep(54.0,56.0,d-broad));
		float shoulder = smoothstep(1.42,2.8,x + broad - 0.45);
		float ledge = smoothstep(0.641,0.77,broad + 0.16 * chips + 0.25 * smoothstep(56.0,60.0,d) - 0.5 * mud);
		vec3 dirt = mix(vec3(0.24,0.14,0.074),vec3(0.56,0.39,0.235),detail);
		dirt = mix(dirt,vec3(0.22,0.155,0.105) * (0.55 + chips),mud);
		dirt = mix(dirt,mix(vec3(0.16,0.19,0.095),vec3(0.36,0.25,0.14),chips),shoulder);
		base = mix(dirt,rock,ledge);
		base *= 0.66 + 0.66 * detail - track * (0.27 - 0.19 * ledge);
		wet = max(wet, mud * (0.39 + 0.24 * chips + 0.37 * track * smoothstep(0.44,0.68,broad + 0.16 * chips)));
	}
	ALBEDO = base * (1.0 - 0.27 * wet);
	ROUGHNESS = mix(0.94,0.39,clamp(wet,0.0,1.0));
	SPECULAR = mix(0.24,0.32,wet);
	NORMAL = normalize(NORMAL + vec3(dFdx(detail),dFdy(detail),0.0) * 0.45);
}
