class_name MostradorTrava
extends Control
## Mostrador de fósforo do teste de trava: ponteiro oscila; armar com o ponteiro dentro da faixa âmbar.

var angulo := 0.0          ## -1..1
var zona := Vector2(0.15, 0.45)
var titulo := "TRAVA 1/3 · PESCOÇO"
var flash := 0.0


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("0d1410")
	sb.border_color = Tema.MOLDURA
	sb.set_border_width_all(8)
	sb.set_corner_radius_all(24)
	draw_style_box(sb, r)
	var c := Vector2(size.x / 2, size.y - 46)
	var raio := minf(size.x * 0.42, size.y - 90)
	var a0 := deg_to_rad(-150.0)
	var a1 := deg_to_rad(-30.0)
	draw_arc(c, raio, a0, a1, 48, Tema.FOSFORO_ESC, 16.0)
	var z0 := lerpf(a0, a1, (zona.x + 1) / 2)
	var z1 := lerpf(a0, a1, (zona.y + 1) / 2)
	draw_arc(c, raio, z0, z1, 16, Tema.AMBAR, 22.0)
	for i in 11:
		var a := lerpf(a0, a1, i / 10.0)
		draw_line(c + Vector2.from_angle(a) * (raio - 26), c + Vector2.from_angle(a) * (raio - 8), Tema.FOSFORO, 3.0)
	var an := lerpf(a0, a1, (angulo + 1) / 2)
	draw_line(c, c + Vector2.from_angle(an) * (raio + 14), Tema.PERIGO if flash > 0 else Tema.FOSFORO, 7.0, true)
	draw_circle(c, 16.0, Tema.FOSFORO)
	var f := Tema.fonte("crt")
	draw_string(f, Vector2(0, 52), titulo, HORIZONTAL_ALIGNMENT_CENTER, size.x, 44, Tema.FOSFORO)
	if flash > 0:
		draw_rect(r.grow(-8), Color(Tema.PERIGO, flash * 0.35))


func dentro() -> bool:
	return angulo >= zona.x and angulo <= zona.y
