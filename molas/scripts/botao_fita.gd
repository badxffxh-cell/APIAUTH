class_name BotaoFita
extends Control
## Botão = etiqueta de fita crepe escrita a marcador. Só toque (InputEventScreenTouch; o mouse do Windows
## chega emulado como toque). Afunda e desentorta no toque, volta com overshoot, clique CRT + vibração curta.

signal apertado

@export var texto := "":
	set(v):
		texto = v
		queue_redraw()
@export var tam_fonte := 40
@export var cor_fita := Tema.FITA
@export var cor_tinta := Tema.TINTA
@export var inclinacao := 0.0
@export var ativo := false:
	set(v):
		ativo = v
		queue_redraw()
@export var cor_ativo := Tema.PERIGO
@export var desativado := false:
	set(v):
		desativado = v
		modulate.a = 0.4 if v else 1.0
var icone: Texture2D
var _premido := false
var _tween: Tween


func _init() -> void:
	custom_minimum_size = Vector2(Jogo.TOQUE_MIN, Jogo.TOQUE_MIN)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE


func _ready() -> void:
	if inclinacao == 0.0:
		inclinacao = randf_range(-3.2, 3.2)
	resized.connect(func(): pivot_offset = size / 2)
	pivot_offset = size / 2
	rotation_degrees = inclinacao


func _gui_input(e: InputEvent) -> void:
	if desativado or not (e is InputEventScreenTouch):
		return
	var t := e as InputEventScreenTouch
	if t.pressed and not _premido:
		_premido = true
		_animar(true)
		Jogo.som("ui_clique_crt", -4.0)
		Jogo.vibrar(18, 0.5)
		accept_event()
	elif not t.pressed and _premido:
		_premido = false
		_animar(false)
		if Rect2(Vector2.ZERO, size).has_point(t.position):
			apertado.emit()
		accept_event()


func _animar(dentro: bool) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	if dentro:
		_tween.tween_property(self, "rotation_degrees", 0.0, 0.05)
		_tween.tween_property(self, "scale", Vector2(0.96, 0.96), 0.05)
	else:
		_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween.tween_property(self, "rotation_degrees", inclinacao, 0.28)
		_tween.tween_property(self, "scale", Vector2.ONE, 0.28)
	queue_redraw()


func tremer() -> void:
	var tw := create_tween()
	for i in 4:
		tw.tween_property(self, "position:x", position.x + (4.0 if i % 2 == 0 else -4.0), 0.03)
	tw.tween_property(self, "position:x", position.x, 0.03)


func _draw() -> void:
	var r := Rect2(Vector2(0, 6.0 if _premido else 0.0), size)
	var cor := cor_fita.darkened(0.12) if ativo else cor_fita
	draw_style_box(Tema.fita_box(cor), r)
	var f := Tema.fonte("marcador")
	var x0 := r.position.x + 26.0
	var largura := r.size.x - 52.0
	if ativo:
		var c := r.position + Vector2(r.size.x - 34, 30)
		draw_circle(c, 13.0, cor_ativo)
		draw_arc(c, 16.0, 0, TAU, 20, cor_tinta, 2.5)
	var linhas_txt := texto.split("\n")
	var maior := 0.0
	for ln in linhas_txt:
		maior = maxf(maior, f.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x)
	var cabe_icone := maior <= largura - 60.0
	if icone and cabe_icone:
		var ih := minf(r.size.y - 44.0, 58.0)
		draw_texture_rect(icone, Rect2(x0 - 6, r.get_center().y - ih / 2, ih, ih), false, cor_tinta)
		x0 += ih + 2.0
		largura -= ih + 2.0
	var linhas := texto.split("\n")
	var tam := tam_fonte
	for ln in linhas:
		while tam > 18 and f.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > largura:
			tam -= 1
	var alt := f.get_height(tam)
	var y := r.get_center().y - alt * linhas.size() / 2.0 + f.get_ascent(tam)
	for ln in linhas:
		draw_string(f, Vector2(x0, y), ln, HORIZONTAL_ALIGNMENT_CENTER, largura, tam, cor_tinta)
		y += alt
