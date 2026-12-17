class_name SlotPeca
extends Control
## Peça na bandeja da oficina: etiqueta de fita com o ícone (render do modelo). Toque inicia o arraste.

signal pegou(slot: SlotPeca, pos_global: Vector2, indice: int)

var id := ""
var nome := ""
var qtd := 1
var icone: Texture2D
var feito := false:
	set(v):
		feito = v
		queue_redraw()
var inclinacao := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(Jogo.TOQUE_MIN, Jogo.TOQUE_MIN)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	inclinacao = randf_range(-2.5, 2.5)
	resized.connect(func(): pivot_offset = size / 2)
	rotation_degrees = inclinacao


func _gui_input(e: InputEvent) -> void:
	if feito or not (e is InputEventScreenTouch):
		return
	var t := e as InputEventScreenTouch
	if t.pressed:
		pegou.emit(self, get_global_transform() * t.position, t.index)
		accept_event()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_style_box(Tema.fita_box(Tema.FITA.darkened(0.25) if feito else Tema.FITA), r)
	var f := Tema.fonte("marcador")
	var ih := size.y - 70.0
	if icone:
		var mod := Color(1, 1, 1, 0.35) if feito else Color.WHITE
		draw_texture_rect(icone, Rect2(size.x / 2 - ih / 2, 6, ih, ih), false, mod)
	var tam := 34
	while tam > 18 and f.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > size.x - 56:
		tam -= 1
	draw_string(f, Vector2(28, size.y - 22), nome, HORIZONTAL_ALIGNMENT_CENTER, size.x - 56, tam, Tema.TINTA)
	if qtd > 1:
		draw_string(f, Vector2(size.x - 86, 50), "x%d" % qtd, HORIZONTAL_ALIGNMENT_RIGHT, 56, 38, Tema.PERIGO)
	if feito:
		draw_line(Vector2(30, size.y * 0.62), Vector2(size.x - 30, size.y * 0.42), Tema.TINTA, 7.0, true)
