class_name TocaFitas
extends Control
## Fitas de Vicente: gravador com a cassete (carretéis girando), etiqueta de fita crepe e legenda sincronizada
## num visor CRT âmbar. Áudio: fita_N.ogg (voz ElevenLabs + chiado e cliques reais). Legendas: data/fitas.json.

signal fechado

var fita := {}
var player: AudioStreamPlayer
var tocando := false
var _ang := 0.0
var cassete: Control
var lb_atual: Label
var lb_antes: Label
var bt_tocar: BotaoFita
var bt_fechar: BotaoFita
var etiqueta: PanelContainer
var area: AreaSegura


func abrir(id: int) -> void:
	var dados: Dictionary = (load("res://data/fitas.json") as JSON).data
	for f in dados["fitas"]:
		if int(f["id"]) == id:
			fita = f
	(etiqueta.get_child(0) as Label).text = String(fita.get("titulo", "FITA"))
	player.stream = Jogo.stream(String(fita.get("audio", "")))
	lb_atual.text = ""
	lb_antes.text = ""
	visible = true
	_layout()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_meta("bloqueio", true)
	visible = false
	var fundo := ColorRect.new()
	fundo.color = Color(0.015, 0.015, 0.015, 0.92)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	area = AreaSegura.new()
	add_child(area)
	cassete = Control.new()
	cassete.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cassete.draw.connect(_desenhar_cassete)
	area.add_child(cassete)
	etiqueta = Tema.etiqueta("FITA", 46, -2.5)
	area.add_child(etiqueta)
	var visor := Tema.visor("", 40, Tema.AMBAR)
	visor.name = "visor"
	lb_atual = visor.get_child(0) as Label
	lb_atual.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lb_atual.custom_minimum_size = Vector2(600, 150)
	lb_atual.add_theme_font_size_override("font_size", 46)
	area.add_child(visor)
	lb_antes = Tema.rotulo("", 32, Tema.FOSFORO_ESC.lightened(0.4))
	lb_antes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	area.add_child(lb_antes)
	bt_tocar = BotaoFita.new()
	bt_tocar.name = "tocar"
	bt_tocar.texto = "TOCAR"
	bt_tocar.tam_fonte = 50
	bt_tocar.apertado.connect(_alternar)
	area.add_child(bt_tocar)
	bt_fechar = BotaoFita.new()
	bt_fechar.name = "fechar_fita"
	bt_fechar.texto = "FECHAR"
	bt_fechar.tam_fonte = 44
	bt_fechar.apertado.connect(_fechar)
	area.add_child(bt_fechar)
	player = AudioStreamPlayer.new()
	player.finished.connect(func(): _parar(false))
	add_child(player)
	area.resized.connect(_layout)
	_layout()


func _layout() -> void:
	var s := area.size
	var retrato := s.x < s.y
	var visor := area.get_node("visor") as Control
	if retrato:
		cassete.position = Vector2(20, 120)
		cassete.size = Vector2(s.x - 40, 300)
		etiqueta.position = Vector2(30, 10)
		visor.position = Vector2(10, 450)
		lb_atual.custom_minimum_size.x = s.x - 60
		lb_antes.position = Vector2(14, 680)
		lb_antes.size.x = s.x - 30
		bt_tocar.size = Vector2((s.x - 30) / 2, 150)
		bt_tocar.position = Vector2(0, s.y - 160)
		bt_fechar.size = Vector2((s.x - 30) / 2, 150)
		bt_fechar.position = Vector2(s.x / 2 + 15, s.y - 160)
	else:
		cassete.position = Vector2(20, 110)
		cassete.size = Vector2(minf(560, s.x * 0.4), 340)
		etiqueta.position = Vector2(40, 10)
		var x := cassete.position.x + cassete.size.x + 40
		visor.position = Vector2(x, 40)
		lb_atual.custom_minimum_size.x = s.x - x - 50
		lb_antes.position = Vector2(x + 10, 270)
		lb_antes.size.x = s.x - x - 40
		bt_tocar.size = Vector2(300, 150)
		bt_tocar.position = Vector2(x, s.y - 170)
		bt_fechar.size = Vector2(280, 150)
		bt_fechar.position = Vector2(s.x - 290, s.y - 170)


func _alternar() -> void:
	if tocando:
		_parar(true)
	else:
		Jogo.som("fita_play", 0.0, 0.0)
		player.play()
		tocando = true
		bt_tocar.texto = "PARAR"


func _parar(com_clique: bool) -> void:
	if com_clique:
		Jogo.som("fita_stop", 0.0, 0.0)
	player.stop()
	tocando = false
	bt_tocar.texto = "TOCAR"


func _fechar() -> void:
	_parar(tocando)
	visible = false
	fechado.emit()


func posicao() -> float:
	return player.get_playback_position() if tocando else 0.0


func mostrar_ate(t: float) -> void:
	## Legenda: frase atual no visor, as anteriores esmaecidas embaixo.
	var atual := ""
	var antes: Array[String] = []
	for f in fita.get("frases", []):
		if float(f["t"]) <= t:
			if atual != "":
				antes.append(atual)
			atual = String(f["texto"])
	lb_atual.text = atual
	lb_antes.text = "\n".join(antes.slice(maxi(0, antes.size() - 3)))


func _process(dt: float) -> void:
	if not visible:
		return
	if tocando:
		_ang += dt * 4.0
		mostrar_ate(posicao())
	cassete.queue_redraw()


func _desenhar_cassete() -> void:
	var r := Rect2(Vector2.ZERO, cassete.size)
	var corpo := StyleBoxFlat.new()
	corpo.bg_color = Color("1d1c20")
	corpo.border_color = Color("3a383e")
	corpo.set_border_width_all(6)
	corpo.set_corner_radius_all(18)
	cassete.draw_style_box(corpo, r)
	var rotulo := Rect2(r.position + Vector2(30, 24), Vector2(r.size.x - 60, r.size.y * 0.42))
	cassete.draw_style_box(Tema.fita_box(Color("e2d6b6")), rotulo)
	cassete.draw_string(Tema.fonte("marcador"), rotulo.position + Vector2(36, 66), String(fita.get("titulo", "")),
			HORIZONTAL_ALIGNMENT_LEFT, rotulo.size.x - 60, 36, Tema.TINTA)
	var janela := Rect2(r.position + Vector2(r.size.x * 0.22, r.size.y * 0.55), Vector2(r.size.x * 0.56, r.size.y * 0.3))
	cassete.draw_rect(janela, Color("0b0c0d"))
	for k in 2:
		var c := janela.position + Vector2(janela.size.x * (0.25 + 0.5 * k), janela.size.y / 2)
		var raio := janela.size.y * 0.36
		cassete.draw_circle(c, raio, Color("e2d6b6"))
		cassete.draw_circle(c, raio * 0.4, Color("1d1c20"))
		for i in 6:
			var a := _ang * (1.0 if k == 0 else 1.0) + i * TAU / 6
			cassete.draw_line(c + Vector2.from_angle(a) * raio * 0.42, c + Vector2.from_angle(a) * raio * 0.9, Color("6b675f"), 4.0)
	cassete.draw_line(janela.position + Vector2(janela.size.x * 0.25, janela.size.y * 0.86),
			janela.position + Vector2(janela.size.x * 0.75, janela.size.y * 0.86), Color("4a3a2a"), 5.0)
