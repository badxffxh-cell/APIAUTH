extends Node3D
## DIA — oficina: montar o Maestro arrastando as peças (endoesqueleto -> servos -> molas -> pele -> máscara)
## e testar as 3 travas de mola num minijogo de timing.

const ORDEM := ["endo", "servos", "molas", "pele", "mascara"]

var pid := "maestro"           ## personagem do dia (Elenco.POR_DIA)
var NOMES := {}
var ICONES := {}
var TRAVAS: Array = []
var bt_fita: BotaoFita
var toca: TocaFitas

var etapa := 0
var cam: Camera3D
var pecas := {}            ## id -> Array[Node3D]
var raiz_pecas: Node3D
var ui: AreaSegura
var slots: Array[SlotPeca] = []
var visor: PanelContainer
var dica: Label
var titulo: PanelContainer
var fantasma: TextureRect
var arrastando: SlotPeca
var indice_toque := -1
var camada_topo: CanvasLayer
# teste das travas
var testando := false
var trava := 0
var t_ponteiro := 0.0
var mostrador: MostradorTrava
var bt_armar: BotaoFita
var bt_testar: BotaoFita
var bt_fim: BotaoFita
var msg: Label
var painel_msg: PanelContainer
var _t := 0.0


func _ready() -> void:
	pid = Elenco.do_dia(Jogo.noite)
	var d: Dictionary = Elenco.DADOS[pid]
	NOMES = {"endo": d["endo"], "servos": "SERVOS", "molas": "TRAVAS DE MOLA", "pele": d["pele"], "mascara": "MÁSCARA"}
	ICONES = {"endo": "chr_%s_endo" % pid, "servos": "prop_servo", "molas": "prop_mola", "pele": "chr_%s_pele" % pid,
		"mascara": "prop_mascara_%s" % pid}
	TRAVAS = d["travas"]
	_montar_3d()
	_montar_ui()
	_atualizar_visor()
	var amb := AudioStreamPlayer.new()
	amb.stream = Jogo.stream("amb_ventilador_zumbido")
	amb.volume_db = -16.0
	add_child(amb)
	amb.play()
	if Jogo.em_captura():
		await _estado_captura(String(Jogo.captura.get("estado", "")))


# ------------------------------------------------------------------------------------------ 3D
func _montar_3d() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.09, 0.09, 0.1)
	env.environment.ambient_light_energy = 1.0
	add_child(env)
	add_child(Mundo.cenario("env_oficina", 1.0, 1.25))
	var ferr := Mundo.objeto("prop_ferramentas")
	ferr.position = Mundo.b2g([0.6, 2.45, 0.95])
	ferr.rotation_degrees.y = 12
	add_child(ferr)
	Mundo.luz(self, Mundo.b2g([0, -0.1, 2.25]), 2.2, 7.0, Color("ffd29a"))
	Mundo.luz(self, Vector3(0.6, 1.7, 2.6), 0.8, 6.0, Color("c9dcff"))
	raiz_pecas = Node3D.new()
	raiz_pecas.position = Vector3(0, 0.04, 0)
	add_child(raiz_pecas)
	var grav := Mundo.objeto("prop_gravador")
	grav.position = Mundo.b2g([-0.35, 2.5, 0.95])
	grav.rotation_degrees.y = -8
	add_child(grav)
	var R := Mundo.rig(pid)
	pecas["endo"] = [Mundo.objeto("chr_%s_endo" % pid)]
	pecas["servos"] = []
	for k in R["servos"]:
		var s := Mundo.objeto("prop_servo")
		s.position = Mundo.b2g(R["servos"][k]) + Vector3(0, -0.05, 0.02)
		s.scale = Vector3.ONE * 0.8
		pecas["servos"].append(s)
	pecas["molas"] = []
	for k in R["molas"]:
		var m := Mundo.objeto("prop_mola")
		m.position = Mundo.b2g(R["molas"][k]) + Vector3(0, -0.08, 0)
		m.scale = Vector3.ONE * 0.75
		pecas["molas"].append(m)
	pecas["pele"] = [Mundo.objeto("chr_%s_pele" % pid)]
	pecas["mascara"] = [Mundo.objeto("prop_mascara_%s" % pid, 1.5)]
	for id in ORDEM:
		for n in pecas[id]:
			(n as Node3D).visible = false
			raiz_pecas.add_child(n)
	cam = Camera3D.new()
	cam.fov = 50.0
	add_child(cam)
	_posicionar_camera()


func _posicionar_camera() -> void:
	var sway := Vector3(sin(_t * 0.35) * 0.06, sin(_t * 0.5) * 0.03, 0)
	var vs := get_viewport().get_visible_rect().size
	cam.keep_aspect = Camera3D.KEEP_WIDTH if vs.x < vs.y else Camera3D.KEEP_HEIGHT
	cam.fov = 62.0 if vs.x < vs.y else 50.0
	cam.transform = Mundo.olhar(Vector3(0.35, 1.7, 4.4) + sway, Vector3(0.1, 0.75, 0))


func _process(dt: float) -> void:
	_t += dt
	_posicionar_camera()
	if testando and mostrador:
		t_ponteiro += dt * (1.6 + trava * 0.5)
		mostrador.angulo = sin(t_ponteiro * 2.2) * 0.98
		mostrador.flash = maxf(0.0, mostrador.flash - dt * 2.5)
		mostrador.queue_redraw()


# ------------------------------------------------------------------------------------------ UI
func _montar_ui() -> void:
	var camada := CanvasLayer.new()
	add_child(camada)
	ui = AreaSegura.new()
	camada.add_child(ui)
	titulo = Tema.etiqueta("DIA %d · OFICINA DO VICENTE" % Jogo.noite, 40, -2.0)
	ui.add_child(titulo)
	visor = Tema.visor("", 40)
	ui.add_child(visor)
	var vd := Tema.visor("ARRASTE A PEÇA ATÉ O SUPORTE", 36, Tema.AMBAR)
	dica = vd.get_child(0) as Label
	ui.add_child(vd)
	painel_msg = Tema.visor("", 38, Tema.AMBAR)
	msg = painel_msg.get_child(0) as Label
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.custom_minimum_size.x = 520
	ui.add_child(painel_msg)
	for id in ORDEM:
		var s := SlotPeca.new()
		s.id = id
		s.name = "peca_" + id
		s.nome = NOMES[id]
		s.qtd = (pecas[id] as Array).size()
		s.icone = load("res://assets/ui/pecas/%s.png" % ICONES[id])
		s.pegou.connect(_pegou)
		ui.add_child(s)
		slots.append(s)
	bt_testar = BotaoFita.new()
	bt_testar.name = "testar_travas"
	bt_testar.texto = "TESTAR\nTRAVAS"
	bt_testar.tam_fonte = 44
	bt_testar.visible = false
	bt_testar.apertado.connect(_iniciar_teste)
	ui.add_child(bt_testar)
	mostrador = MostradorTrava.new()
	mostrador.visible = false
	mostrador.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(mostrador)
	bt_armar = BotaoFita.new()
	bt_armar.name = "armar"
	bt_armar.texto = "ARMAR"
	bt_armar.tam_fonte = 56
	bt_armar.visible = false
	bt_armar.apertado.connect(_armar)
	ui.add_child(bt_armar)
	bt_fim = BotaoFita.new()
	bt_fim.name = "encerrar"
	bt_fim.texto = "ENCERRAR\nEXPEDIENTE"
	bt_fim.tam_fonte = 42
	bt_fim.visible = false
	bt_fim.apertado.connect(func(): Jogo.ir("noite"))
	ui.add_child(bt_fim)
	bt_fita = BotaoFita.new()
	bt_fita.name = "ouvir_fita"
	bt_fita.texto = "OUVIR\nFITA %d" % Jogo.noite
	bt_fita.tam_fonte = 36
	bt_fita.cor_fita = Color("e7d9b0")
	bt_fita.apertado.connect(func(): toca.abrir(Jogo.noite))
	ui.add_child(bt_fita)
	var camada_fita := CanvasLayer.new()
	camada_fita.layer = 4
	add_child(camada_fita)
	toca = TocaFitas.new()
	camada_fita.add_child(toca)
	camada_topo = CanvasLayer.new()
	camada_topo.layer = 5
	add_child(camada_topo)
	fantasma = TextureRect.new()
	fantasma.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fantasma.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fantasma.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fantasma.visible = false
	camada_topo.add_child(fantasma)
	ui.resized.connect(_layout)
	_layout()


func _layout() -> void:
	var s := ui.size
	var retrato := s.x < s.y
	titulo.position = Vector2(6, 4)
	visor.position = Vector2(6, 92) if retrato else Vector2(s.x - visor.size.x - 6, 6)
	bt_fita.size = Vector2(230, 128)
	bt_fita.position = Vector2(s.x - 236, 100) if not retrato else Vector2(s.x - 236, 170)
	var gap := 14.0
	var cols := 3 if retrato else 5
	var sw := minf(250.0, (s.x - gap * (cols - 1)) / cols)
	var sh := 180.0
	var linhas := ceili(slots.size() / float(cols))
	for i in slots.size():
		var c := i % cols
		var l := i / cols
		slots[i].size = Vector2(sw, sh)
		var largura_linha := sw * mini(cols, slots.size() - l * cols) + gap * (mini(cols, slots.size() - l * cols) - 1)
		slots[i].position = Vector2((s.x - largura_linha) / 2 + c * (sw + gap), s.y - (linhas - l) * (sh + gap) + gap)
	var vd := dica.get_parent() as Control
	vd.position = Vector2((s.x - vd.size.x) / 2, s.y - linhas * (sh + gap) - 70)
	painel_msg.visible = msg.text != ""
	painel_msg.reset_size()
	painel_msg.position = Vector2(6, 178) if retrato else Vector2(6, 96)
	var bw := 360.0
	bt_testar.size = Vector2(bw, 150)
	bt_testar.position = Vector2(s.x - bw - 10, s.y - 170)
	bt_fim.size = Vector2(bw, 150)
	bt_fim.position = Vector2(s.x - bw - 10, s.y - 170)
	if retrato:
		mostrador.size = Vector2(s.x - 40, 330)
		mostrador.position = Vector2(20, s.y - 560)
		bt_armar.size = Vector2(s.x - 80, 170)
		bt_armar.position = Vector2(40, s.y - 200)
	else:
		mostrador.size = Vector2(540, 330)
		mostrador.position = Vector2(s.x - 560, s.y / 2 - 250)
		bt_armar.size = Vector2(400, 170)
		bt_armar.position = Vector2(s.x - 470, s.y - 190)


func _atualizar_visor() -> void:
	var l := visor.get_child(0) as Label
	if etapa < ORDEM.size():
		l.text = "ETAPA %d/5 · %s" % [etapa + 1, NOMES[ORDEM[etapa]]]
	else:
		l.text = "TRAVAS %d/%d" % [trava, TRAVAS.size()] if testando else "MONTAGEM OK"
	visor.reset_size()
	_layout.call_deferred()


# ------------------------------------------------------------------------------------------ arraste
func _pegou(slot: SlotPeca, pos: Vector2, indice: int) -> void:
	arrastando = slot
	indice_toque = indice
	fantasma.texture = slot.icone
	fantasma.size = Vector2(220, 220) * ui.k
	fantasma.position = pos - fantasma.size / 2
	fantasma.visible = true
	slot.modulate.a = 0.5


func _input(e: InputEvent) -> void:
	if arrastando == null:
		return
	if e is InputEventScreenDrag and (e as InputEventScreenDrag).index == indice_toque:
		fantasma.position = (e as InputEventScreenDrag).position - fantasma.size / 2
	elif e is InputEventScreenTouch and not (e as InputEventScreenTouch).pressed and (e as InputEventScreenTouch).index == indice_toque:
		_soltar((e as InputEventScreenTouch).position)


func _zona_maestro() -> Rect2:
	var topo := cam.unproject_position(raiz_pecas.global_position + Vector3(0, 2.55, 0))
	var pe := cam.unproject_position(raiz_pecas.global_position)
	var meia := (pe.y - topo.y) * 0.32
	return Rect2(topo.x - meia, topo.y, meia * 2, pe.y - topo.y)


func _soltar(pos: Vector2) -> void:
	var slot := arrastando
	arrastando = null
	slot.modulate.a = 1.0
	if not _zona_maestro().has_point(pos):
		_voltar_fantasma(slot)
		return
	if slot.id != ORDEM[etapa]:
		_voltar_fantasma(slot)
		_set_msg("PRIMEIRO: %s" % NOMES[ORDEM[etapa]])
		Jogo.vibrar(60, 0.8)
		Jogo.som("ui_clique_crt", 0.0, 0.2)
		_tremer(painel_msg)
		return
	fantasma.visible = false
	_set_msg("")
	slot.feito = true
	_encaixar(slot.id)


func _voltar_fantasma(slot: SlotPeca) -> void:
	var tw := create_tween()
	tw.tween_property(fantasma, "position", slot.get_global_rect().get_center() - fantasma.size / 2, 0.2)
	tw.tween_callback(func(): fantasma.visible = false)


func _set_msg(t: String) -> void:
	msg.text = t
	_layout()


func _tremer(c: Control) -> void:
	var x := c.position.x
	var tw := create_tween()
	for i in 4:
		tw.tween_property(c, "position:x", x + (6.0 if i % 2 == 0 else -6.0), 0.035)
	tw.tween_property(c, "position:x", x, 0.035)


func _encaixar(id: String, instantaneo := false) -> void:
	var lista: Array = pecas[id]
	var tw := create_tween()
	for i in lista.size():
		var n := lista[i] as Node3D
		var final_pos := n.position
		var final_esc := n.scale
		n.visible = true
		if instantaneo:
			continue
		match id:
			"endo", "pele", "mascara":
				n.position = final_pos + Vector3(0, 0.9 if id == "endo" else 0.5, 0)
				tw.tween_property(n, "position", final_pos, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
				tw.tween_callback(func(): Jogo.som("servo_girando", -2.0); Jogo.vibrar(45, 0.9))
			_:
				n.scale = Vector3.ONE * 0.01
				tw.tween_property(n, "scale", final_esc, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				var s := "servo_girando" if id == "servos" else "mola_catraca"
				tw.tween_callback(func(): Jogo.som(s, -6.0, 0.12); Jogo.vibrar(22, 0.6))
	tw.tween_callback(_proxima_etapa.bind(id))
	if instantaneo:
		tw.kill()
		_proxima_etapa(id)


func _proxima_etapa(id: String) -> void:
	if id == "pele":
		for k in ["endo", "servos", "molas"]:
			for n in pecas[k]:
				(n as Node3D).visible = false
	etapa += 1
	_atualizar_visor()
	if etapa >= ORDEM.size():
		dica.get_parent().visible = false
		for s in slots:
			s.visible = false
		_set_msg(("O TRAJE ESTÁ MONTADO. TESTE AS TRAVAS." if pid == "cao" else "%s ESTÁ MONTADO. TESTE AS TRAVAS." % Elenco.nome(pid)))
		bt_testar.visible = true


# ------------------------------------------------------------------------------------------ travas
func _iniciar_teste() -> void:
	bt_testar.visible = false
	bt_fita.visible = false
	testando = true
	trava = 0
	mostrador.visible = true
	bt_armar.visible = true
	_preparar_trava()


func _preparar_trava() -> void:
	var largura := 0.36 - trava * 0.07
	var centro := randf_range(-0.55, 0.55)
	mostrador.zona = Vector2(centro - largura / 2, centro + largura / 2)
	mostrador.titulo = "TRAVA %d/%d · %s" % [trava + 1, TRAVAS.size(), TRAVAS[trava]]
	_set_msg("TOQUE EM ARMAR COM O PONTEIRO NA FAIXA ÂMBAR")
	_atualizar_visor()


func _armar() -> void:
	if not testando:
		return
	if mostrador.dentro():
		Jogo.som("mola_catraca", 0.0)
		Jogo.vibrar(30, 0.7)
		trava += 1
		if trava >= TRAVAS.size():
			_fim_teste()
		else:
			_preparar_trava()
	else:
		Jogo.som("mola_disparando", 2.0)
		Jogo.vibrar(260, 1.0)
		mostrador.flash = 1.0
		_set_msg("A MOLA DISPAROU! ARME DE NOVO.")
		_tremer(painel_msg)
		var tw := create_tween()
		var m := raiz_pecas
		for i in 6:
			tw.tween_property(m, "rotation:y", 0.05 * (1 if i % 2 == 0 else -1), 0.04)
		tw.tween_property(m, "rotation:y", 0.0, 0.05)


func _fim_teste() -> void:
	testando = false
	bt_fita.visible = true
	mostrador.visible = false
	bt_armar.visible = false
	_set_msg("TRAVAS ARMADAS. SE ELAS SEGURAREM, O TRAJE PODE SER VESTIDO." if pid == "cao" else "TRAVAS ARMADAS. O EXPEDIENTE ACABOU.")
	_atualizar_visor()
	bt_fim.visible = true


# ------------------------------------------------------------------------------------------ prints
func _estado_captura(estado: String) -> void:
	match estado:
		"montagem":
			for id in ["endo", "servos"]:
				_encaixar(id, true)
				slots[ORDEM.find(id)].feito = true
			await get_tree().process_frame
			var z := _zona_maestro()
			fantasma.texture = slots[2].icone
			fantasma.size = Vector2(220, 220) * ui.k
			fantasma.position = z.get_center() + Vector2(z.size.x * 0.9, -40) - fantasma.size / 2
			fantasma.visible = true
			slots[2].modulate.a = 0.5
		"travas":
			for id in ORDEM:
				_encaixar(id, true)
			_iniciar_teste()
			trava = 1
			_preparar_trava()
			mostrador.zona = Vector2(0.1, 0.42)
		"fita":
			toca.abrir(Jogo.noite)
			toca.tocando = true
			toca._ang = 1.0
			toca.mostrar_ate(7.0)
			toca.bt_tocar.texto = "PARAR"
			toca.set_process(false)
			toca.cassete.queue_redraw()
	await get_tree().create_timer(1.2).timeout
	Jogo.relatorio_captura(toca if estado == "fita" else ui)
