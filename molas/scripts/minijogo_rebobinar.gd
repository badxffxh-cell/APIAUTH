class_name MinijogoRebobinar
extends Control
## Rebobinar a trava de mola NO RITMO: o marcador gira; toque GIRAR quando ele passa num dente (4 por volta).
## 6 acertos armam a mola; 3 erros ou o tempo acabar = a mola dispara.

signal terminou(sucesso: bool)

const DENTES := [0.0, 90.0, 180.0, 270.0]
const TOLERANCIA := 17.0
var ang := 0.0
var vel := 150.0            ## graus/s (~0,6 s entre dentes)
var acertos := 0
var erros := 0
var tempo := 11.0
var ativo := false
var _flash_dente := -1
var _flash := 0.0
var painel: Control
var bt_girar: BotaoFita
var lb: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel = Control.new()
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.draw.connect(_desenhar)
	add_child(painel)
	lb = Tema.rotulo("", 40, Tema.AMBAR)
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	painel.add_child(lb)
	bt_girar = BotaoFita.new()
	bt_girar.name = "girar"
	bt_girar.texto = "GIRAR"
	bt_girar.tam_fonte = 60
	bt_girar.icone = load("res://assets/ui/icones/mola.svg")
	bt_girar.apertado.connect(_girar)
	add_child(bt_girar)
	resized.connect(_layout)
	_layout()


func abrir() -> void:
	ang = 0.0
	acertos = 0
	erros = 0
	tempo = 11.0
	ativo = true
	visible = true
	_texto()


func _layout() -> void:
	var retrato := size.x < size.y
	if retrato:
		painel.size = Vector2(size.x - 40, 470)
		painel.position = Vector2(20, size.y / 2 - 420)
		bt_girar.size = Vector2(size.x - 80, 180)
		bt_girar.position = Vector2(40, painel.position.y + painel.size.y + 30)
	else:
		painel.size = Vector2(560, 460)
		painel.position = Vector2(size.x / 2 - 470, size.y / 2 - 250)
		bt_girar.size = Vector2(380, 190)
		bt_girar.position = Vector2(painel.position.x + painel.size.x + 40, size.y / 2 - 60)
	lb.size = Vector2(painel.size.x, 50)
	lb.position = Vector2(0, painel.size.y - 64)


func _texto() -> void:
	lb.text = "VOLTAS %d/6   ·   %.0f s" % [acertos, ceilf(tempo)]


func _process(dt: float) -> void:
	if not ativo:
		return
	ang = fmod(ang + vel * dt, 360.0)
	tempo -= dt
	_flash = maxf(0.0, _flash - dt * 3.0)
	_texto()
	painel.queue_redraw()
	if tempo <= 0.0:
		_fim(false)


func _girar() -> void:
	if not ativo:
		return
	var melhor := 999.0
	var idx := -1
	for i in DENTES.size():
		var d := absf(wrapf(ang - DENTES[i], -180.0, 180.0))
		if d < melhor:
			melhor = d
			idx = i
	if melhor <= TOLERANCIA:
		acertos += 1
		_flash_dente = idx
		_flash = 1.0
		Jogo.som("mola_catraca", 0.0)
		Jogo.vibrar(25, 0.7)
		if acertos >= 6:
			_fim(true)
	else:
		erros += 1
		Jogo.som("ui_clique_crt", 2.0, 0.25)
		Jogo.vibrar(70, 1.0)
		bt_girar.tremer()
		if erros >= 3:
			_fim(false)


func _fim(ok: bool) -> void:
	ativo = false
	visible = false
	terminou.emit(ok)


func _desenhar() -> void:
	var r := Rect2(Vector2.ZERO, painel.size)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("0d1410")
	sb.border_color = Tema.MOLDURA
	sb.set_border_width_all(8)
	sb.set_corner_radius_all(26)
	painel.draw_style_box(sb, r)
	var f := Tema.fonte("crt")
	painel.draw_string(f, Vector2(0, 54), "REBOBINE A TRAVA NO RITMO", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 44, Tema.FOSFORO)
	var c := Vector2(r.size.x / 2, r.size.y / 2 + 6)
	var raio := minf(r.size.x, r.size.y) * 0.3
	painel.draw_arc(c, raio, 0, TAU, 48, Tema.FOSFORO_ESC, 10.0)
	for i in DENTES.size():
		var a := deg_to_rad(DENTES[i] - 90.0)
		var cor := Tema.AMBAR if (i == _flash_dente and _flash > 0) else Tema.FOSFORO
		painel.draw_line(c + Vector2.from_angle(a) * (raio - 22), c + Vector2.from_angle(a) * (raio + 22), cor, 9.0)
	var am := deg_to_rad(ang - 90.0)
	painel.draw_circle(c + Vector2.from_angle(am) * raio, 15.0, Tema.AMBAR)
	# a mola no centro aperta a cada volta
	var voltas := 3 + acertos
	var alt := raio * 1.1
	var pts := PackedVector2Array()
	for i in voltas * 12 + 1:
		var t := i / float(voltas * 12)
		pts.append(c + Vector2(sin(t * voltas * TAU) * raio * 0.32, (t - 0.5) * alt * (1.0 - acertos * 0.07)))
	painel.draw_polyline(pts, Tema.FOSFORO, 5.0, true)
