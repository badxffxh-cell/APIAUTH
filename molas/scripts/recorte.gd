class_name Recorte
extends Control
## Recorte de jornal (a história de Vicente aparece só aqui e nas fitas). Papel, fita crepe nos cantos, tipografia de jornal.

signal fechado

var titulo := "LANCHONETE DO MAESTRO REABRE COM NOVA BANDA MECÂNICA"
var cabecalho := "GAZETA DO VALE  ·  QUINTA-FEIRA, 14 DE MARÇO DE 1985"
var corpo := "O engenheiro Vicente Rocha apresentou ontem os novos bonecos animados da casa, construídos por ele mesmo na oficina dos fundos. Perguntado sobre o fechamento repentino da antiga unidade da Rua das Acácias, no ano passado, Rocha preferiu não comentar.\n\nA polícia informou que o caso aberto naquela época segue sem suspeitos."
var papel: Panel
var bt: BotaoFita


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_meta("bloqueio", true)
	var fundo := ColorRect.new()
	fundo.color = Color(0.02, 0.02, 0.02, 0.9)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	var area := AreaSegura.new()
	add_child(area)
	papel = Panel.new()
	var sb := StyleBoxTexture.new()
	sb.texture = load("res://assets/ui/papel_jornal.png")
	papel.add_theme_stylebox_override("panel", sb)
	papel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(papel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 50
	v.offset_right = -50
	v.offset_top = 40
	v.offset_bottom = -30
	papel.add_child(v)
	var cab := Tema.rotulo(cabecalho, 26, Color("3f3b36"), "jornal")
	cab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(cab)
	var linha := ColorRect.new()
	linha.color = Color("3f3b36")
	linha.custom_minimum_size = Vector2(0, 4)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(linha)
	var t := Tema.rotulo(titulo, 52, Color("1c1a17"), "jornal_negrito")
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var c := Tema.rotulo(corpo, 30, Color("2b2824"), "jornal")
	c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(c)
	for i in 2:
		var fita := TextureRect.new()
		fita.texture = load("res://assets/ui/fita_crepe.png")
		fita.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fita.size = Vector2(220, 56)
		fita.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fita.set_meta("lado", i)
		papel.add_child(fita)
	bt = BotaoFita.new()
	bt.name = "continuar"
	bt.texto = "CONTINUAR"
	bt.tam_fonte = 48
	bt.apertado.connect(func(): fechado.emit())
	area.add_child(bt)
	area.resized.connect(_layout.bind(area))
	_layout(area)



func _layout(area: AreaSegura) -> void:
	var s := area.size
	var retrato := s.x < s.y
	if retrato:
		papel.size = Vector2(s.x - 30, s.y - 260)
		papel.position = Vector2(15, 20)
		bt.size = Vector2(s.x - 80, 150)
		bt.position = Vector2(40, s.y - 170)
	else:
		papel.size = Vector2(minf(s.x - 480, 1000), s.y - 30)
		papel.position = Vector2(40, 10)
		bt.size = Vector2(340, 150)
		bt.position = Vector2(s.x - 370, s.y - 180)
	papel.pivot_offset = papel.size / 2
	papel.rotation_degrees = -1.6
	for f in papel.get_children():
		if f is TextureRect:
			var lado := int(f.get_meta("lado"))
			f.position = Vector2(-40 if lado == 0 else papel.size.x - 180, -18)
			f.pivot_offset = f.size / 2
			f.rotation_degrees = -28 if lado == 0 else 24
