// Visão de dentro do traje de cobre: só os dois buracos dos olhos da máscara. Borda de cobre, respiração sutil,
// "abertura" fecha os olhos no fim. Overlay 2D barato (um retângulo, sem textura).
shader_type canvas_item;

uniform float abertura : hint_range(0.0, 1.2) = 1.0;
uniform float respiracao = 0.0;
uniform float aspecto = 2.16;
uniform vec4 cobre : source_color = vec4(0.45, 0.26, 0.13, 1.0);

float buraco(vec2 uv, vec2 c) {
	vec2 d = (uv - c) * vec2(aspecto, 1.0);
	return length(d / vec2(0.42, 0.36));
}

void fragment() {
	float r = 1.0 + respiracao * 0.015;
	vec2 uv = UV;
	float b = min(buraco(uv, vec2(0.32, 0.48)), buraco(uv, vec2(0.68, 0.48))) / max(abertura * r, 0.001);
	float dentro = 1.0 - smoothstep(0.92, 1.0, b);
	float aro = smoothstep(0.86, 0.98, b) * (1.0 - smoothstep(1.0, 1.08, b));
	vec3 cor = mix(vec3(0.0), cobre.rgb * 0.55, aro);
	COLOR = vec4(cor, 1.0 - dentro * (1.0 - aro * 0.6));
}
