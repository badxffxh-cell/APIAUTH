// Tela CRT de segurança: curvatura, fósforo monocromático, scanline, chiado, vinheta e "pulo" ao trocar de canal.
shader_type canvas_item;

uniform vec4 fosforo : source_color = vec4(0.49, 1.0, 0.6, 1.0);
uniform float monocromo : hint_range(0.0, 1.0) = 1.0;
uniform float curvatura = 0.07;
uniform float scan : hint_range(0.0, 1.0) = 0.28;
uniform float linhas = 300.0;
uniform float ruido : hint_range(0.0, 1.0) = 0.07;
uniform float vinheta : hint_range(0.0, 1.0) = 0.6;
uniform float salto = 0.0;
uniform float brilho = 1.5;
uniform float apagado : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	c *= 1.0 + curvatura * dot(c, c);
	vec2 uv = c * 0.5 + 0.5;
	uv.y = fract(uv.y + salto);
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		COLOR = vec4(0.015, 0.018, 0.016, 1.0);
	} else {
		vec3 col = texture(TEXTURE, uv).rgb;
		float l = dot(col, vec3(0.299, 0.587, 0.114));
		col = mix(col, fosforo.rgb * l * 1.7, monocromo) * brilho;
		col *= 1.0 - scan * (0.5 + 0.5 * sin(uv.y * linhas * 6.2831));
		float n = hash(uv * vec2(431.0, 293.0) + vec2(TIME * 37.0, TIME * 59.0));
		col += (n - 0.5) * ruido + fosforo.rgb * (n - 0.5) * ruido * 2.0 * apagado;
		col *= mix(1.0, smoothstep(1.35, 0.35, length(c)), vinheta);
		col = mix(col, fosforo.rgb * n * 0.35, apagado);
		COLOR = vec4(col, 1.0);
	}
}
