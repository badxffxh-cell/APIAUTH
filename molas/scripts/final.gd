extends Node3D
## NOITE FINAL — Vicente veste o traje de cobre e tenta sair pelos fundos: oficina -> corredor -> salão -> saída.
## Joystick (polegar esquerdo) anda; arrastar no resto da tela olha. As máquinas só andam quando você NÃO olha
## para elas. Correr afrouxa as travas de mola do traje (medidor TRAVAS). Pego antes da saída: tente de novo.
## Na saída a porta bate, as máquinas cercam, as molas disparam. Nada de sangue: som, tremor, olhos se fechando.

const POS_CORR := Vector3(0, 0, 3)
const POS_PALCO := Vector3(4, 0, 16)
const SAIDA := Vector3(9.6, 0, 17.6)
const VEL_ANDAR := 2.0
const VEL_CORRER := 3.4
const VEL_MAQUINA := 1.35
const ALCANCE := 0.95

var jogador: CharacterBody3D
var cam: Camera3D
var luz_traje: OmniLight3D
var yaw := PI
var pitch := -0.05
var travas := 100.0
var fase := "oficina"
var acabou := false
var maquinas: Array[Node3D] = []
var pivos: Array[Node3D] = []
var oficina: Node3D
var corredor: Node3D
var salao: Node3D
var porta_saida: Node3D
var _dist_passo := 0.0
var _t_rangido := 0.0
var _assustou_corredor := false
var _parado := {}

var olhos: ColorRect
var mat_olhos: ShaderMaterial
var ui: AreaSegura
var objetivo: PanelContainer
var dica: Label
var visor_travas: PanelContainer
var lb_travas: Label
var barra: ColorRect
var joy: Joystick
var resp: AudioStreamPlayer
var coracao: AudioStreamPlayer
var amb: AudioStreamPlayer
var caixinha: AudioStreamPlayer3D
var camada_fim: CanvasLayer


func _ready() -> void:
	Jogo.noite = 6
	_montar_mundo()
	_montar_jogador()
	_montar_maquinas()
	_montar_hud()
	if Jogo.em_captura():
		await _estado_captura(String(Jogo.captura.get("estado", "")))


# ============================================================================== mundo
func _montar_mundo() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.05, 0.05, 0.065)
	add_child(env)
	oficina = Mundo.cenario("env_oficina", 0.4, 1.2, 0.5)
	add_child(oficina)
	corredor = Mundo.cenario("env_corredor_passagem", 0.3, 1.25, 0.55)
	corredor.position = POS_CORR
	corredor.rotation_degrees.y = 180.0
	add_child(corredor)
	salao = Mundo.cenario("env_palco", 0.4, 1.25, 0.5)
	salao.position = POS_PALCO
	salao.rotation_degrees.y = 180.0
	add_child(salao)
	for n in [oficina, corredor, salao]:
		for mi in Mundo.malhas(n):
			mi.create_trimesh_collision()   # colisão gerada da própria malha do cenário (não é primitiva)
	porta_saida = Mundo.objeto("prop_porta")
	porta_saida.position = Vector3(10.06, 2.36, 17.6)
	porta_saida.rotation_degrees.y = -90.0
	add_child(porta_saida)
	var placa := Label3D.new()
	placa.text = "SAÍDA"
	placa.font = Tema.fonte("crt")
	placa.font_size = 96
	placa.modulate = Color("46d27a")
	placa.position = Vector3(9.95, 2.62, 17.6)
	placa.rotation_degrees.y = -90.0
	placa.pixel_size = 0.004
	add_child(placa)
	Mundo.luz(self, Vector3(9.2, 2.4, 17.6), 0.7, 4.0, Color("46d27a"))
	Mundo.luz(self, Vector3(0, 2.3, -0.1), 1.1, 6.0, Color("ffd29a"))
	for x in [0.0, 4.0, 7.5]:
		var s := SpotLight3D.new()
		s.light_energy = 3.0
		s.spot_range = 9.0
		s.spot_angle = 26.0
		s.light_color = Color("ffd8a0")
		s.light_cull_mask = Mundo.CAMADA_OBJETO
		add_child(s)
		s.global_position = Vector3(x, 3.0, 17.4)
		s.look_at(Vector3(x, 1.2, 19.8))
	Mundo.luz(self, Vector3(4, 2.4, 13.5), 0.8, 7.0, Color("ffc77d"))
	amb = AudioStreamPlayer.new()
	amb.stream = Jogo.stream("amb_salao_vazio")
	amb.volume_db = -8.0
	add_child(amb)
	amb.play()
	caixinha = AudioStreamPlayer3D.new()
	caixinha.stream = Jogo.stream("mus_caixinha")
	add_child(caixinha)


func _montar_jogador() -> void:
	jogador = CharacterBody3D.new()
	jogador.position = Vector3(0.9, 0.05, 1.3)
	add_child(jogador)
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()   # colisor do jogador (forma de colisão, não modelo visível)
	cap.radius = 0.3
	cap.height = 1.75
	col.shape = cap
	col.position.y = 0.9
	jogador.add_child(col)
	cam = Camera3D.new()
	cam.position = Vector3(0, 1.72, 0)
	cam.fov = 70.0
	cam.current = true
	jogador.add_child(cam)
	luz_traje = Mundo.luz(cam, Vector3(0, 0, -0.3), 0.55, 5.5, Color("ffcf9a"), false)
	resp = AudioStreamPlayer.new()
	resp.stream = Jogo.stream("amb_respiracao_traje")
	resp.volume_db = -6.0
	add_child(resp)
	resp.play()
	coracao = AudioStreamPlayer.new()
	coracao.stream = Jogo.stream("amb_coracao")
	coracao.volume_db = -20.0
	add_child(coracao)
	coracao.play()


func _montar_maquinas() -> void:
	for id in Elenco.ANIMATRONICOS:
		var n := Node3D.new()
		var corpo := Mundo.objeto(Elenco.modelo(id, true), 2.5)
		n.add_child(corpo)
		var piv := Node3D.new()
		piv.position = Mundo.b2g(Mundo.rig(id)["bico_charneira"])
		n.add_child(piv)
		var mand := Mundo.objeto(Elenco.mandibula(id, true))
		mand.position = -piv.position
		piv.add_child(mand)
		var som := AudioStreamPlayer3D.new()
		som.name = "som"
		som.position.y = 1.2
		som.unit_size = 4.0
		n.add_child(som)
		n.set_meta("id", id)
		add_child(n)
		maquinas.append(n)
		pivos.append(piv)
		_no_palco(n)


func _no_palco(n: Node3D) -> void:
	var id := String(n.get_meta("id"))
	var p: Vector3 = salao.transform * Mundo.b2g(Elenco.DADOS[id]["palco"])
	n.global_transform = Transform3D(Basis(Vector3.UP, PI), p)


# ============================================================================== HUD
func _montar_hud() -> void:
	var c1 := CanvasLayer.new()
	c1.layer = 1
	add_child(c1)
	olhos = ColorRect.new()
	olhos.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	olhos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat_olhos = ShaderMaterial.new()
	mat_olhos.shader = load("res://assets/shaders/traje.gdshader")
	olhos.material = mat_olhos
	c1.add_child(olhos)
	var c2 := CanvasLayer.new()
	c2.layer = 2
	add_child(c2)
	ui = AreaSegura.new()
	c2.add_child(ui)
	objetivo = Tema.etiqueta("SAIA PELOS FUNDOS.", 38, -1.5)
	ui.add_child(objetivo)
	var vd := Tema.visor("CORRER SOLTA AS TRAVAS DO TRAJE.", 34, Tema.AMBAR)
	dica = vd.get_child(0) as Label
	ui.add_child(vd)
	visor_travas = Tema.visor("", 40)
	var vb := VBoxContainer.new()
	visor_travas.remove_child(visor_travas.get_child(0))
	visor_travas.add_child(vb)
	lb_travas = Tema.rotulo("TRAVAS 100%", 46, Tema.FOSFORO)
	vb.add_child(lb_travas)
	barra = ColorRect.new()
	barra.custom_minimum_size = Vector2(260, 18)
	barra.color = Tema.FOSFORO
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(barra)
	ui.add_child(visor_travas)
	joy = Joystick.new()
	joy.name = "joystick"
	ui.add_child(joy)
	ui.resized.connect(_layout)
	_layout()


func _layout() -> void:
	var s := ui.size
	objetivo.position = Vector2(4, 4)
	var vd := dica.get_parent() as Control
	vd.reset_size()
	vd.position = Vector2((s.x - vd.size.x) / 2, s.y - vd.size.y - 4)
	visor_travas.reset_size()
	visor_travas.position = Vector2(s.x - visor_travas.size.x, 0)
	joy.position = Vector2(0, s.y * 0.3)
	joy.size = Vector2(s.x * 0.45, s.y * 0.7)
	var vp := get_viewport().get_visible_rect().size
	mat_olhos.set_shader_parameter("aspecto", vp.x / vp.y)


func _objetivo(t: String) -> void:
	(objetivo.get_child(0) as Label).text = t
	objetivo.reset_size()


# ============================================================================== laço
func _unhandled_input(e: InputEvent) -> void:
	if acabou:
		return
	if e is InputEventScreenDrag:
		var d := (e as InputEventScreenDrag).relative / ui.k
		yaw -= d.x * 0.0045
		pitch = clampf(pitch - d.y * 0.0035, -0.6, 0.5)


func _physics_process(dt: float) -> void:
	var vs := get_viewport().get_visible_rect().size
	cam.keep_aspect = Camera3D.KEEP_WIDTH if vs.x < vs.y else Camera3D.KEEP_HEIGHT
	jogador.rotation.y = yaw
	cam.rotation.x = pitch
	mat_olhos.set_shader_parameter("respiracao", sin(Time.get_ticks_msec() * 0.0025))
	if acabou:
		return
	var v := joy.vetor
	var correndo := v.length() > 0.85
	var dir := (jogador.global_transform.basis * Vector3(v.x, 0, v.y))
	dir.y = 0
	var vel := dir.normalized() * (VEL_CORRER if correndo else VEL_ANDAR) * minf(1.0, v.length() * 1.2) if v.length() > 0.12 else Vector3.ZERO
	jogador.velocity.x = vel.x
	jogador.velocity.z = vel.z
	jogador.velocity.y = 0.0 if jogador.is_on_floor() else jogador.velocity.y - 9.8 * dt
	var antes := jogador.global_position
	jogador.move_and_slide()
	_dist_passo += (jogador.global_position - antes).length()
	if _dist_passo > (1.1 if correndo else 0.85):
		_dist_passo = 0.0
		Jogo.som("passo_correndo" if correndo else "passo_metal", -10.0 if not correndo else -4.0, 0.12)
	_atualizar_fase()
	var perigo := _mover_maquinas(dt)
	travas += dt * ((-10.0 if correndo else (1.5 if vel != Vector3.ZERO else 3.0)) - (4.0 if perigo < 3.2 else 0.0))
	travas = clampf(travas, 0.0, 100.0)
	lb_travas.text = "TRAVAS %d%%" % ceili(travas)
	barra.custom_minimum_size.x = 260.0 * travas / 100.0
	barra.color = Tema.PERIGO if travas < 30.0 else (Tema.AMBAR if travas < 60.0 else Tema.FOSFORO)
	coracao.volume_db = lerpf(-22.0, -2.0, clampf(1.0 - perigo / 8.0, 0.0, 1.0))
	_t_rangido -= dt
	if travas < 55.0 and _t_rangido <= 0.0:
		_t_rangido = randf_range(1.5, 3.5) * travas / 55.0 + 0.6
		Jogo.som("traje_rangido", -4.0)
		Jogo.vibrar(30, 0.5)
	if travas <= 0.0:
		_morte(false)
	elif perigo < ALCANCE:
		_morte(false)


func _atualizar_fase() -> void:
	var p := jogador.global_position
	if fase == "oficina" and p.z > 3.4:
		fase = "corredor"
		_objetivo("ATRAVESSE O CORREDOR.")
	elif fase == "corredor" and p.z > 6.0 and not _assustou_corredor:
		_assustou_corredor = true
		_susto_corredor()
	elif fase == "corredor" and p.z > 11.3:
		fase = "salao"
		_objetivo("SAÍDA À DIREITA.")
		dica.text = "ELES SÓ ANDAM QUANDO VOCÊ NÃO OLHA."
		dica.get_parent().visible = true
		Jogo.som("risada_mecanica", -2.0)
		Jogo.vibrar(60, 0.7)
	elif fase == "salao" and Vector2(p.x - SAIDA.x, p.z - SAIDA.z).length() < 1.3:
		_cercado()


func _susto_corredor() -> void:
	var cab := maquinas[2]
	cab.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 0, 10.4))
	cab.look_at(Vector3(jogador.global_position.x, 0, jogador.global_position.z), Vector3.UP, true)
	var som := cab.get_node("som") as AudioStreamPlayer3D
	som.stream = Jogo.variacao("cabrita_cantarolar")
	som.play()
	await get_tree().create_timer(1.3).timeout
	Jogo.som("lampada_estourando", 0.0)
	Jogo.vibrar(120, 1.0)
	Mundo.energia(corredor, 0.04)
	_no_palco(cab)
	await get_tree().create_timer(0.35).timeout
	Mundo.energia(corredor, 0.3)


## Máquinas no salão: andam até Vicente só quando estão fora do campo de visão. Devolve a menor distância.
func _mover_maquinas(dt: float) -> float:
	var menor := 99.0
	var p := jogador.global_position
	var frente := -cam.global_transform.basis.z
	frente.y = 0
	frente = frente.normalized()
	var meia := deg_to_rad(cam.fov * 0.5 * maxf(1.0, get_viewport().get_visible_rect().size.aspect() * 0.75))
	for n in maquinas:
		var d := Vector3(p.x - n.global_position.x, 0, p.z - n.global_position.z)
		var dist := d.length()
		menor = minf(menor, dist)
		if fase != "salao":
			continue
		var visto := frente.dot(-d.normalized()) > cos(meia)
		var id := String(n.get_meta("id"))
		if visto:
			if not _parado.get(id, true):
				_parado[id] = true
				var s := n.get_node("som") as AudioStreamPlayer3D
				s.stream = Jogo.variacao("servo_girando")
				s.play()
			continue
		_parado[id] = false
		var passo := d.normalized() * VEL_MAQUINA * dt
		var np := n.global_position + passo
		np.y = 0.6 if np.z > 18.4 else 0.0
		n.global_position = np
		n.look_at(Vector3(p.x, np.y, p.z), Vector3.UP, true)
	return menor


# ============================================================================== fim
func _cercado() -> void:
	acabou = true
	fase = "cercado"
	jogador.velocity = Vector3.ZERO
	Jogo.som("porta_batendo", 4.0, 0.0)
	Jogo.vibrar(200, 1.0)
	var tw := create_tween()
	tw.tween_property(porta_saida, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_objetivo("A PORTA NÃO ABRE.")
	await get_tree().create_timer(0.7).timeout
	Jogo.som("energia_queda", 0.0)
	for n in [oficina, corredor, salao]:
		Mundo.energia(n, 0.05)
	luz_traje.light_energy = 0.35
	var p := jogador.global_position
	for i in maquinas.size():
		var o := (i - 1.5) * 0.75
		var pos := p + Vector3(-sin(yaw + o), 0, -cos(yaw + o)) * 1.35
		pos.y = 0.0
		maquinas[i].global_position = pos
		maquinas[i].look_at(Vector3(p.x, 0, p.z), Vector3.UP, true)
		Mundo.brilho(maquinas[i].get_child(0) as Node3D, 6.0)
	caixinha.global_position = p + Vector3(0, 1.5, 0)
	caixinha.play()
	await get_tree().create_timer(2.6).timeout
	_morte(true)


func _morte(canonica: bool) -> void:
	if fase == "morto":
		return
	fase = "morto"
	acabou = true
	caixinha.stop()
	for k in 4:
		get_tree().create_timer(k * 0.18).timeout.connect(func():
			Jogo.som("mola_disparando" if k % 2 else "molas_morte", 4.0, 0.08)
			Jogo.vibrar(260, 1.0))
	for piv in pivos:
		create_tween().tween_property(piv, "rotation:x", 0.7, 0.15)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(cam, "rotation:z", 0.5, 0.9).set_trans(Tween.TRANS_BACK)
	tw.tween_property(cam, "position:y", 1.2, 0.9)
	tw.tween_method(func(v): mat_olhos.set_shader_parameter("abertura", v), 1.0, 0.0, 1.6).set_delay(0.5)
	tw.tween_property(resp, "volume_db", -60.0, 1.4)
	tw.tween_property(coracao, "volume_db", -60.0, 2.2).set_delay(0.6)
	await get_tree().create_timer(3.0).timeout
	resp.stop()
	coracao.stop()
	amb.stop()
	camada_fim = CanvasLayer.new()
	camada_fim.layer = 10
	add_child(camada_fim)
	if canonica:
		var r := Recorte.new()
		r.numero = 6
		r.texto_botao = "FIM"
		camada_fim.add_child(r)
		r.fechado.connect(func():
			r.queue_free()
			_creditos())
	else:
		_tela_tentar()


func _fundo_estatica(raiz: Control) -> void:
	var est := TextureRect.new()
	est.texture = load("res://assets/ui/papel_jornal.png")
	est.set_anchors_preset(Control.PRESET_FULL_RECT)
	est.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	est.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/crt.gdshader")
	m.set_shader_parameter("apagado", 1.0)
	m.set_shader_parameter("fosforo", Tema.AMBAR)
	est.material = m
	raiz.add_child(est)


func _tela_tentar() -> void:
	var raiz := Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_STOP
	raiz.set_meta("bloqueio", true)
	camada_fim.add_child(raiz)
	_fundo_estatica(raiz)
	var a := AreaSegura.new()
	raiz.add_child(a)
	var t := Tema.rotulo("AS TRAVAS SOLTARAM", 100, Tema.AMBAR)
	a.add_child(t)
	var b1 := BotaoFita.new()
	b1.name = "tentar"
	b1.texto = "TENTAR\nDE NOVO"
	b1.tam_fonte = 46
	b1.apertado.connect(func(): Jogo.ir("final"))
	a.add_child(b1)
	var b2 := BotaoFita.new()
	b2.name = "menu"
	b2.texto = "MENU"
	b2.tam_fonte = 46
	b2.apertado.connect(func(): Jogo.ir("menu"))
	a.add_child(b2)
	var lay := func():
		var s := a.size
		t.position = Vector2(s.x / 2 - 420, s.y * 0.2)
		b1.size = Vector2(340, 150)
		b2.size = Vector2(260, 150)
		b1.position = Vector2(s.x / 2 - 330, s.y - 200)
		b2.position = Vector2(s.x / 2 + 40, s.y - 200)
	a.resized.connect(lay)
	lay.call()


func _creditos() -> void:
	Jogo.dia_max = 6
	Jogo.noite = 6
	Jogo.salvar()
	var raiz := Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_STOP
	raiz.set_meta("bloqueio", true)
	camada_fim.add_child(raiz)
	_fundo_estatica(raiz)
	var a := AreaSegura.new()
	raiz.add_child(a)
	var t := Tema.rotulo("MOLAS", 170, Tema.AMBAR)
	a.add_child(t)
	var f := Tema.rotulo("FIM", 70, Tema.FOSFORO)
	a.add_child(f)
	var txt := Tema.rotulo("Vicente Rocha nunca foi encontrado.\n\nModelos: receitas do Blender (gamedev-studio)  ·  Sons e vozes: ElevenLabs\nFontes: VT323, Permanent Marker, Old Standard TT", 32, Tema.FOSFORO)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	a.add_child(txt)
	var b := BotaoFita.new()
	b.name = "menu"
	b.texto = "MENU"
	b.tam_fonte = 46
	b.apertado.connect(func(): Jogo.ir("menu"))
	a.add_child(b)
	var lay := func():
		var s := a.size
		t.position = Vector2(30, 10)
		f.position = Vector2(40, 190)
		txt.position = Vector2(40, 300)
		txt.size.x = s.x - 80
		b.size = Vector2(260, 150)
		b.position = Vector2(s.x - 280, s.y - 170)
	a.resized.connect(lay)
	lay.call()


# ============================================================================== prints
func _estado_captura(estado: String) -> void:
	match estado:
		"salao":
			fase = "salao"
			jogador.global_position = Vector3(3.2, 0.05, 13.2)
			yaw = PI + 0.35
			travas = 64.0
			for i in maquinas.size():
				maquinas[i].global_position = Vector3([1.6, 4.4, 6.6, 2.8][i], 0, [17.2, 16.6, 17.6, 15.8][i])
				maquinas[i].look_at(Vector3(3.2, 0, 13.2), Vector3.UP, true)
			_objetivo("SAÍDA À DIREITA.")
			dica.text = "ELES SÓ ANDAM QUANDO VOCÊ NÃO OLHA."
			dica.get_parent().visible = true
		"cercado":
			fase = "salao"
			jogador.global_position = SAIDA + Vector3(-1.0, 0.05, 0)
			yaw = -PI * 0.5
			_cercado()
			await get_tree().create_timer(1.25).timeout
			set_physics_process(false)
			Jogo.relatorio_captura(self)
			return
		"fim":
			acabou = true
			fase = "morto"
			mat_olhos.set_shader_parameter("abertura", 0.0)
			camada_fim = CanvasLayer.new()
			camada_fim.layer = 10
			add_child(camada_fim)
			_creditos()
	await get_tree().create_timer(1.0).timeout
	Jogo.relatorio_captura(self)
