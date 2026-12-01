shader_type spatial;
// calçada do parque: placas de pedra alternadas, pela posição no mundo

uniform vec3 pedra : source_color = vec3(0.80, 0.73, 0.60);
uniform vec3 rejunte : source_color = vec3(0.62, 0.55, 0.44);
uniform vec2 placa = vec2(1.2, 0.8);
varying vec2 pos;

void vertex() { pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }

void fragment() {
	vec2 p = pos / placa;
	p.x += 0.5 * mod(floor(p.y), 2.0);
	float tom = fract(sin(dot(floor(p), vec2(12.9, 78.2))) * 4375.5);
	vec2 b = min(fract(p), 1.0 - fract(p)) * placa;
	float d = min(b.x, b.y), w = fwidth(pos.x) + 0.005;
	ALBEDO = mix(rejunte, pedra * (0.92 + 0.12 * tom), smoothstep(0.02 - w, 0.02 + w, d));
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
