shader_type spatial;
// gramado: manchas suaves em dois tons, pela posição no mundo

uniform vec3 clara : source_color = vec3(0.50, 0.72, 0.28);
uniform vec3 escura : source_color = vec3(0.38, 0.62, 0.22);
varying vec2 pos;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float ruido(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }

void fragment() {
	float n = ruido(pos * 0.35) * 0.7 + ruido(pos * 1.7) * 0.3;
	ALBEDO = mix(escura, clara, smoothstep(0.35, 0.65, n));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
