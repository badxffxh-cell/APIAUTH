extends Control
## Menu: o palco ao vivo num monitor CRT de segurança; fitas crepe coladas no vidro como botões.

var _vp: SubViewport
var _cam: Camera3D
var _t := 0.0
var _ui: AreaSegura
var _botoes: Array[BotaoFita] = []
var _titulo: Label
var _sub: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fundo := ColorRect.new()
	fundo.color = Tema.FUNDO
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	_montar_palco()
	var tela := TextureRect.new()
	tela.texture = _vp.get_texture()
	tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tela.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/crt.gdshader")
	m.set_shader_parameter("brilho", 1.9)
	m.set_shader_parameter("curvatura", 0.05)
	tela.material = m
	add_child(tela)

	_ui = AreaSegura.new()
	add_child(_ui)
	_titulo = Tema.rotulo("MOLAS", 190, Tema.AMBAR)
	_ui.add_child(_titulo)
	_sub = Tema.rotulo("LANCHONETE DO MAESTRO  ·  1985", 44, Tema.FOSFORO)
	_ui.add_child(_sub)
	if Jogo.noite > 1 or Jogo.dia_max > 1:
		var rotulo := "CONTINUAR\nNOITE FINAL" if Jogo.noite >= 6 else "CONTINUAR\nDIA %d" % Jogo.noite
		var b1 := _botao(rotulo, 46, -2.5)
		b1.apertado.connect(func(): Jogo.ir("final" if Jogo.noite >= 6 else "oficina"))
		var b2 := _botao("NOVO\nJOGO", 40, 2.0)
		b2.apertado.connect(Jogo.novo_jogo)
	else:
		var b1 := _botao("INICIAR\nEXPEDIENTE", 46, -2.5)
		b1.apertado.connect(Jogo.novo_jogo)
		var b2 := _botao("PULAR PARA\nA NOITE 1", 38, 2.0)
		b2.apertado.connect(func(): Jogo.noite = 1; Jogo.ir("noite"))
	_ui.resized.connect(_layout)
	_layout()

	var amb := AudioStreamPlayer.new()
	amb.stream = Jogo.stream("mus_caixinha")
	amb.volume_db = -14.0
	add_child(amb)
	amb.play()
	if Jogo.em_captura():
		await get_tree().create_timer(1.0).timeout
		Jogo.relatorio_captura(self)


func _botao(txt: String, tam: int, incl: float) -> BotaoFita:
	var b := BotaoFita.new()
	b.texto = txt
	b.tam_fonte = tam
	b.inclinacao = incl
	b.name = txt.replace("\n", "_")
	_ui.add_child(b)
	_botoes.append(b)
	return b


func _layout() -> void:
	var s := _ui.size
	var retrato := s.x < s.y
	_titulo.position = Vector2(8, -30)
	_sub.position = Vector2(14, 150)
	var bw := 400.0 if not retrato else s.x - 60.0
	var bh := 150.0
	for i in _botoes.size():
		var b := _botoes[i]
		b.size = Vector2(bw, bh if i == 0 else 136.0)
		if retrato:
			b.position = Vector2(30, s.y - (2 - i) * 200.0 - 10)
		else:
			b.position = Vector2(s.x - bw - 10, s.y - 340 + i * 175.0)


func _montar_palco() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(960, 540)
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.BLACK
	_vp.add_child(env)
	var raiz := Node3D.new()
	_vp.add_child(raiz)
	raiz.add_child(Mundo.cenario("env_palco", 0.75))
	for i in clampi(maxi(Jogo.dia_max, Jogo.noite), 1, 4):
		var id: String = Elenco.ANIMATRONICOS[i]
		var m := Mundo.objeto(Elenco.modelo(id, Jogo.dia_max >= 6), 2.0)
		m.position = Mundo.b2g(Elenco.DADOS[id]["palco"])
		raiz.add_child(m)
	var spot := SpotLight3D.new()
	spot.position = Vector3(0, 3.0, -1.6)
	spot.light_energy = 6.0
	spot.spot_range = 6.0
	spot.spot_angle = 28.0
	spot.light_color = Color("ffd8a0")
	spot.light_cull_mask = Mundo.CAMADA_OBJETO
	raiz.add_child(spot)
	spot.look_at(Vector3(0, 1.6, -3.6))
	Mundo.luz(raiz, Vector3(0, 1.5, 0.5), 0.6, 6.0, Color("8fa8ff"))
	_cam = Camera3D.new()
	_cam.fov = 48.0
	raiz.add_child(_cam)
	_posicionar_camera()


func _posicionar_camera() -> void:
	var vs := get_viewport_rect().size
	_cam.keep_aspect = Camera3D.KEEP_WIDTH if vs.x < vs.y else Camera3D.KEEP_HEIGHT
	var x := sin(_t * 0.12) * 1.4
	_cam.transform = Mundo.olhar(Vector3(x, 1.9, 1.8), Vector3(x * 0.3, 1.7, -3.6))


func _process(dt: float) -> void:
	_t += dt
	_posicionar_camera()
