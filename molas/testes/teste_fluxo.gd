extends Node
## Teste automatizado da fatia vertical (headless): injeta TOQUES reais (InputEventScreenTouch/Drag) e confere o estado.
## Rodar: godot --headless --path . res://testes/teste_fluxo.tscn

var falhas := 0
var ok := 0


func _ready() -> void:
	get_tree().create_timer(150.0).timeout.connect(func():
		print("[teste] TEMPO ESGOTADO: ", ok, " ok, ", falhas, " falha(s)")
		get_tree().quit(2))
	await _teste_oficina()
	await _teste_noite_controles()
	await _teste_noite_porta_fechada()
	await _teste_noite_susto()
	await _teste_noite_apagao()
	await _teste_noite_amanhecer()
	print("\n[teste] %d ok, %d falha(s)" % [ok, falhas])
	get_tree().quit(1 if falhas else 0)


func checar(cond: bool, msg: String) -> void:
	if cond:
		ok += 1
		print("  OK   ", msg)
	else:
		falhas += 1
		print("  FALHA ", msg)


func esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout


func toque(pos: Vector2, pressed: bool, idx := 0) -> void:
	var t := InputEventScreenTouch.new()
	t.position = pos
	t.pressed = pressed
	t.index = idx
	get_viewport().push_input(t)


func arrastar(pos: Vector2, rel: Vector2, idx := 0) -> void:
	var d := InputEventScreenDrag.new()
	d.position = pos
	d.relative = rel
	d.index = idx
	get_viewport().push_input(d)


func tocar(c: Control) -> void:
	var p := c.get_global_rect().get_center()
	toque(p, true)
	await get_tree().process_frame
	toque(p, false)
	await get_tree().process_frame


func _cena(nome: String) -> Node:
	var n := (load("res://scenes/%s.tscn" % nome) as PackedScene).instantiate()
	add_child(n)
	await get_tree().process_frame
	await get_tree().process_frame
	return n


# ------------------------------------------------------------------------------------------ oficina
func _teste_oficina() -> void:
	print("[teste] oficina: montagem por arraste + travas")
	var of = await _cena("oficina")
	var zona: Rect2 = of._zona_maestro()
	var slot_mascara: SlotPeca = of.slots[4]
	await _soltar_slot(slot_mascara, zona.get_center())
	checar(of.etapa == 0, "máscara fora de ordem é recusada (etapa continua 0)")
	checar(of.msg.text.begins_with("PRIMEIRO"), "aviso de ordem errada aparece")
	for i in 5:
		await _soltar_slot(of.slots[i], zona.get_center())
		await esperar(1.6)
		checar(of.etapa == i + 1, "peça %s encaixada (etapa %d)" % [of.ORDEM[i], of.etapa])
	await _soltar_slot(of.slots[0], Vector2(5, 5))
	checar(of.bt_testar.visible, "botão TESTAR TRAVAS aparece após a montagem")
	await tocar(of.bt_testar)
	checar(of.testando and of.mostrador.visible, "teste das travas começa")
	of.set_process(false)
	of.mostrador.angulo = of.mostrador.zona.x - 0.3
	await tocar(of.bt_armar)
	checar(of.trava == 0, "armar fora da faixa: a mola dispara (trava continua 0)")
	for k in 3:
		of.mostrador.angulo = (of.mostrador.zona.x + of.mostrador.zona.y) / 2.0
		await tocar(of.bt_armar)
	checar(of.trava == 3 and of.bt_fim.visible, "3 travas armadas e ENCERRAR EXPEDIENTE visível")
	of.queue_free()
	await get_tree().process_frame


func _soltar_slot(slot: SlotPeca, destino: Vector2) -> void:
	var p := slot.get_global_rect().get_center()
	toque(p, true, 1)
	await get_tree().process_frame
	arrastar((p + destino) / 2, (destino - p) / 2, 1)
	await get_tree().process_frame
	arrastar(destino, (destino - p) / 2, 1)
	await get_tree().process_frame
	toque(destino, false, 1)
	await get_tree().process_frame


# ------------------------------------------------------------------------------------------ noite
func _teste_noite_controles() -> void:
	print("[teste] noite: portas, luz, tablet, câmeras, trava de mola")
	var n = await _cena("noite")
	n.horas_mola.clear()
	await tocar(n.bt_porta[0])
	await esperar(0.5)
	checar(n.porta[0] and is_equal_approx(n.portas[0].position.y, 0.0), "porta esquerda fecha (persiana desce)")
	await tocar(n.bt_luz[1])
	checar(n.luz[1] and n.luzes_porta[1].light_energy > 0.0, "luz do corredor direito acende")
	checar(n._uso() == 3, "uso de energia sobe para 3 barras")
	var e0: float = n.energia
	await esperar(1.0)
	checar(n.energia < e0, "energia drena com o tempo")
	await tocar(n.bt_cams)
	checar(n.tablet_aberto and n.tablet.visible and get_viewport().disable_3d, "tablet abre e o 3D principal é desligado")
	await tocar(n.bts_mapa[3])
	checar(n.cam_atual == 3, "toque no mapa troca para a CAM 2B")
	await tocar(n.bt_cams)
	checar(not n.tablet_aberto and not get_viewport().disable_3d, "tablet fecha e o 3D volta")
	var y0: float = n.yaw_alvo
	toque(Vector2(640, 300), true, 2)
	arrastar(Vector2(700, 300), Vector2(60, 0), 2)
	toque(Vector2(700, 300), false, 2)
	await get_tree().process_frame
	checar(n.yaw_alvo > y0, "arrastar o dedo gira a visão")
	n._mola_evento()
	checar(n.mola_ativa and n.bt_rebobinar.visible, "evento de trava: alerta e REBOBINAR aparecem")
	await tocar(n.bt_rebobinar)
	checar(n.minijogo.visible and n.minijogo.ativo, "minijogo de rebobinar abre")
	n.minijogo.vel = 0.0
	n.minijogo.ang = 45.0
	await tocar(n.minijogo.bt_girar)
	checar(n.minijogo.erros == 1, "tocar fora do dente conta erro")
	for k in 6:
		n.minijogo.ang = [0.0, 90.0, 180.0, 270.0][k % 4]
		await tocar(n.minijogo.bt_girar)
	checar(not n.mola_ativa and not n.minijogo.visible, "6 voltas no ritmo: trava armada")
	n.queue_free()
	get_viewport().disable_3d = false
	await get_tree().process_frame


func _teste_noite_porta_fechada() -> void:
	print("[teste] noite: Maestro bate na porta fechada e volta")
	var n = await _cena("noite")
	n.horas_mola.clear()
	n.set("NIVEL_IA", 0)
	n._mover(n.L.O_PERTO)
	n._mover(n.L.O_PORTA)
	checar(n.t_ataque > 0.0, "na porta, começa a contagem do ataque")
	await tocar(n.bt_porta[0])
	n.t_ataque = 0.05
	await esperar(0.3)
	checar(n.lugar == n.L.SALAO and not n.fim, "porta fechada: ele volta ao salão, sem susto")
	n.queue_free()
	await get_tree().process_frame


func _teste_noite_susto() -> void:
	print("[teste] noite: porta aberta = susto")
	var n = await _cena("noite")
	n.horas_mola.clear()
	n._mover(n.L.L_PORTA)
	n.t_ataque = 0.05
	await esperar(0.3)
	checar(n.fim, "porta aberta: susto dispara (fim de turno)")
	await esperar(2.0)
	checar(n.camada_fim != null and n.camada_fim.get_child_count() > 0, "tela FIM DO TURNO aparece")
	n.queue_free()
	await get_tree().process_frame


func _teste_noite_apagao() -> void:
	print("[teste] noite: energia acaba = apagão")
	var n = await _cena("noite")
	n.horas_mola.clear()
	await tocar(n.bt_porta[1])
	n.energia = 0.05
	await esperar(0.6)
	checar(n.apagao and not n.porta[1], "apagão: portas abrem sozinhas")
	checar(n.bt_cams.desativado, "apagão: botões desativados")
	n.queue_free()
	await get_tree().process_frame


func _teste_noite_amanhecer() -> void:
	print("[teste] noite: 06:00 = vitória + recorte")
	var n = await _cena("noite")
	n.horas_mola.clear()
	n.t_noite = 6.0 * Jogo.SEGUNDOS_POR_HORA - 0.2
	await esperar(0.5)
	checar(n.fim and n.lb_hora.text == "06:00", "relógio chega a 06:00")
	await esperar(3.0)
	var r = n.camada_fim.get_child(0) if n.camada_fim else null
	checar(r is Recorte, "recorte de jornal aparece")
	n.queue_free()
	await get_tree().process_frame
