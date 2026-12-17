class_name Joystick
extends Control
## Joystick dinâmico para o polegar esquerdo: a base aparece onde o dedo encosta (metade esquerda).
## Desenhado como aro de fósforo + botão de fita crepe. vetor = -1..1 (x direita, y para baixo).

var vetor := Vector2.ZERO
var raio := 110.0
var _indice := -1
var _base := Vector2.ZERO
var _dedo := Vector2.ZERO
var _repouso := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(func(): _repouso = Vector2(raio + 40, size.y - raio - 30); queue_redraw())


func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed and _indice < 0:
			_indice = t.index
			_base = t.position
			_dedo = t.position
			Jogo.vibrar(10, 0.3)
		elif not t.pressed and t.index == _indice:
			_indice = -1
			vetor = Vector2.ZERO
		accept_event()
		queue_redraw()
	elif e is InputEventScreenDrag and (e as InputEventScreenDrag).index == _indice:
		_dedo = (e as InputEventScreenDrag).position
		var d := _dedo - _base
		vetor = d.limit_length(raio) / raio
		accept_event()
		queue_redraw()


func ativo() -> bool:
	return _indice >= 0


func _draw() -> void:
	var c := _base if ativo() else _repouso
	var k := c + vetor * raio
	draw_circle(c, raio, Color(0.05, 0.08, 0.06, 0.45))
	draw_arc(c, raio, 0, TAU, 40, Tema.FOSFORO if ativo() else Tema.FOSFORO_ESC, 5.0)
	draw_arc(c, raio * 0.86, 0, TAU, 40, Color(Tema.FOSFORO, 0.25), 2.0)
	draw_style_box(Tema.fita_box(), Rect2(k - Vector2(58, 40), Vector2(116, 80)))
	draw_string(Tema.fonte("marcador"), k + Vector2(-48, 12), "ANDAR", HORIZONTAL_ALIGNMENT_CENTER, 96, 26, Tema.TINTA)
