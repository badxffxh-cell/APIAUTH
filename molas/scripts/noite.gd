extends Node3D
## NOITES 1–5 — escritório, 00:00 às 06:00. Tablet de câmeras, 2 portas, luz do corredor, energia limitada,
## travas de mola falhando (rebobinar no ritmo), apagão, susto com vibração. Só toque.
## A cada noite entra mais um animatrônico (montado no dia): Maestro (os dois corredores), Tamborim (leste, baquetas),
## Dona Cabrita (oeste, cantarola) e Dentuço (some do palco se você não olhar a CAM 1A e reaparece numa porta).
## Noites 4 e 5: versões desgastadas. Noite 5: o traje de cobre muda de lugar na oficina.

enum L { PALCO, SALAO, OFICINA, O_LONGE, O_PERTO, O_PORTA, L_LONGE, L_PERTO, L_PORTA }

const NOITES := {
	1: {"ativos": {"maestro": 5}, "dreno": 0.105, "molas": 2, "gasto": false, "traje": false},
	2: {"ativos": {"maestro": 7, "tamborim": 6}, "dreno": 0.113, "molas": 2, "gasto": false, "traje": false},
	3: {"ativos": {"maestro": 8, "tamborim": 8, "cabrita": 6}, "dreno": 0.12, "molas": 3, "gasto": false, "traje": false},
	4: {"ativos": {"maestro": 10, "tamborim": 9, "cabrita": 8, "dentuco": 8}, "dreno": 0.127, "molas": 3, "gasto": true, "traje": false},
	5: {"ativos": {"maestro": 12, "tamborim": 11, "cabrita": 10, "dentuco": 10}, "dreno": 0.134, "molas": 4, "gasto": true, "traje": true},
}
const INTERVALO := {"maestro": 4.6, "tamborim": 3.7, "cabrita": 5.0, "dentuco": 5.0}
const TEMPO_NA_PORTA := {"maestro": 7.0, "tamborim": 5.5, "cabrita": 6.5, "dentuco": 6.0}
const PACIENCIA_DENTUCO := {4: 38.0, 5: 28.0}
const DRENO_POR_USO := 0.075
const PORTA_ABERTA_Y := 2.36
const POS_PALCO := Vector3(0, 0, -26)
const POS_OFICINA := Vector3(24, 0, 4)
const YAW_MAX := 1.12
const ENERGIA_SALA := {"escritorio": 0.62, "corredor": 0.36, "palco": 0.55, "oficina": 0.32}
const POSES_TRAJE := [[-2.6, 2.2, 0.0, 160.0], [-1.0, 0.6, 0.0, 120.0], [1.4, -1.2, 0.0, 200.0]]


class Anim:
	var id := ""
	var no: Node3D
	var corpo: Node3D
	var pivo: Node3D
	var som: AudioStreamPlayer3D
	var lugar := 0
	var nivel := 0
	var t_ia := 0.0
	var t_ataque := -1.0
	var visto := [false, false]


var cfg: Dictionary
var t_noite := 0.0
var energia := 100.0
var porta := [false, false]
var luz := [false, false]
var t_luz := [0.0, 0.0]
var tablet_aberto := false
var cam_atual := 0
var anims: Array[Anim] = []
var t_sem_ver_palco := 0.0
var apagao := false
var fim := false
var yaw := 0.0
var yaw_alvo := 0.0
var horas_mola: Array[float] = []
var mola_ativa := false
var mola_de: Anim
var t_mola := 0.0
var _shake := 0.0
var _t_pisca := 2.0
var _t_traje := 30.0
var _pose_traje := 0

var escritorio: Node3D
var corr: Array[Node3D] = []
var palco: Node3D
var oficina_env: Node3D
var portas: Array[Node3D] = []
var luzes_porta: Array[OmniLight3D] = []
var luzes_fixas: Array[Light3D] = []
var traje: Node3D
var caixinha: AudioStreamPlayer3D
var helice: Node3D
var cam: Camera3D
var vp_cam: SubViewport
var cam_seg: Camera3D
var cams := []
var amb: AudioStreamPlayer

var hud: AreaSegura
var topo: AreaSegura
var lb_hora: Label
var lb_noite: Label
var lb_energia: Label
var barras: Array[ColorRect] = []
var painel_hora: PanelContainer
var painel_energia: PanelContainer
var bt_porta: Array[BotaoFita] = []
var bt_luz: Array[BotaoFita] = []
var bt_cams: BotaoFita
var bt_rebobinar: BotaoFita
var alerta: PanelContainer
var tablet: Control
var tablet_area: AreaSegura
var moldura: Panel
var tela_cam: TextureRect
var mat_crt: ShaderMaterial
var lb_cam: Label
var lb_rec: Label
var lb_data: Label
var lb_sinal: Label
var bts_mapa: Array[BotaoFita] = []
var minijogo: MinijogoRebobinar
var flash: ColorRect
var camada_fim: CanvasLayer
var cartao: Control


func _ready() -> void:
	Jogo.noite = clampi(Jogo.noite, 1, 5)
	cfg = NOITES[Jogo.noite]
	_montar_mundo()
	_montar_elenco()
	_montar_cameras()
	_montar_hud()
	_montar_tablet()
	_montar_topo()
	for k in int(cfg["molas"]):
		var faixa := 5.0 / float(cfg["molas"])
		horas_mola.append(randf_range(0.8 + k * faixa, 0.8 + (k + 0.8) * faixa) * Jogo.SEGUNDOS_POR_HORA)
	_atualizar_hud()
	if Jogo.em_captura():
		await _estado_captura(String(Jogo.captura.get("estado", "")))
	elif not Jogo.captura.has("teste"):
		_cartao_noite()


func _data() -> String:
	return "%02d/03/85" % (12 + Jogo.noite)


# ============================================================================== mundo
func _montar_mundo() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.03, 0.035, 0.05)
	add_child(env)
	escritorio = Mundo.cenario("env_escritorio", ENERGIA_SALA["escritorio"], 1.25, 0.35)
	add_child(escritorio)
	for i in 2:
		var c := Mundo.cenario("env_corredor", ENERGIA_SALA["corredor"], 1.25, 0.55)
		c.position = Vector3(-3.0 if i == 0 else 3.0, 0, 0.8)
		c.rotation_degrees.y = 90.0 if i == 0 else -90.0
		add_child(c)
		corr.append(c)
		var p := Mundo.objeto("prop_porta")
		p.position = Vector3(-3.05 if i == 0 else 3.05, PORTA_ABERTA_Y, 0.8)
		p.rotation_degrees.y = 90.0 if i == 0 else -90.0
		add_child(p)
		portas.append(p)
		luzes_porta.append(Mundo.luz(c, Vector3(0, 2.3, -0.9), 0.0, 6.0, Color("ffe9c4"), false))
		for z in [-2.5, -6.0]:
			luzes_fixas.append(Mundo.luz(c, Vector3(0, 2.5, z), 0.5, 4.5, Color("fff0d0")))
	palco = Mundo.cenario("env_palco", ENERGIA_SALA["palco"], 1.25)
	palco.position = POS_PALCO
	add_child(palco)
	oficina_env = Mundo.cenario("env_oficina", ENERGIA_SALA["oficina"], 1.2)
	oficina_env.position = POS_OFICINA
	add_child(oficina_env)
	var mesa := [["prop_ventilador", Vector3(-1.0, 0.785, -0.55), 25.0], ["prop_telefone", Vector3(0.48, 0.785, -0.36), -15.0],
		["prop_tablet", Vector3(-0.42, 0.785, -0.42), 12.0], ["prop_recorte_jornal", Vector3(0.05, 0.79, -0.28), 8.0]]
	for d in mesa:
		var o := Mundo.objeto(d[0], 1.2)
		o.position = d[1]
		o.rotation_degrees.y = d[2]
		add_child(o)
		if d[0] == "prop_ventilador":
			helice = Mundo.objeto("sm_ventilador_helice")
			helice.position = Vector3(0, 0.285, 0.035)
			o.add_child(helice)
	luzes_fixas.append(Mundo.luz(self, Vector3(0, 2.4, 0.2), 0.8, 6.0, Color("dfeaff")))
	luzes_fixas.append(Mundo.luz(self, Vector3(0.74, 1.05, -0.25), 0.5, 2.5, Color("ffc67a")))
	for x in [-2.6, 0.0, 2.8]:
		var spot := SpotLight3D.new()
		spot.light_energy = 4.0
		spot.spot_range = 10.0
		spot.spot_angle = 26.0
		spot.light_color = Color("ffd8a0")
		spot.light_cull_mask = Mundo.CAMADA_OBJETO
		add_child(spot)
		spot.global_position = POS_PALCO + Mundo.b2g([x * 0.8, 1.2, 3.1])
		spot.look_at(POS_PALCO + Mundo.b2g([x, 3.6, 1.6]))
		luzes_fixas.append(spot)
	luzes_fixas.append(Mundo.luz(self, POS_PALCO + Mundo.b2g([0, -1.5, 2.4]), 0.9, 6.5, Color("ffc77d")))
	luzes_fixas.append(Mundo.luz(self, POS_OFICINA + Mundo.b2g([0, -0.1, 2.25]), 0.9, 6.0, Color("ffd29a")))
	caixinha = AudioStreamPlayer3D.new()
	caixinha.stream = Jogo.stream("mus_caixinha")
	add_child(caixinha)
	amb = AudioStreamPlayer.new()
	amb.stream = Jogo.stream("amb_ventilador_zumbido")
	amb.volume_db = -10.0
	add_child(amb)
	amb.play()
	cam = Camera3D.new()
	cam.fov = 64.0
	cam.position = Vector3(0, 1.25, 1.3)
	cam.current = true
	add_child(cam)


func _montar_elenco() -> void:
	var gasto: bool = cfg["gasto"]
	for i in mini(Jogo.noite, Elenco.ANIMATRONICOS.size()):
		var id: String = Elenco.ANIMATRONICOS[i]
		var a := Anim.new()
		a.id = id
		a.nivel = int(cfg["ativos"].get(id, 0))
		a.no = Node3D.new()
		add_child(a.no)
		a.corpo = Mundo.objeto(Elenco.modelo(id, gasto), 1.0)
		a.no.add_child(a.corpo)
		a.pivo = Node3D.new()
		a.pivo.position = Mundo.b2g(Mundo.rig(id)["bico_charneira"])
		a.no.add_child(a.pivo)
		var mand := Mundo.objeto(Elenco.mandibula(id, gasto))
		mand.position = -a.pivo.position
		a.pivo.add_child(mand)
		a.som = AudioStreamPlayer3D.new()
		a.som.position = Vector3(0, 1.2, 0)
		a.som.unit_size = 4.0
		a.no.add_child(a.som)
		anims.append(a)
		_mover(a, L.PALCO, true)
	if cfg["traje"]:
		traje = Mundo.objeto("chr_cao_desgastado", 1.0)
		add_child(traje)
		_pose_do_traje(0)


func _pose_do_traje(k: int) -> void:
	_pose_traje = k
	var p: Array = POSES_TRAJE[k]
	traje.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(p[3])), POS_OFICINA + Mundo.b2g([p[0], p[1], p[2]]))


func lugar_xf(a: Anim, l: int) -> Transform3D:
	var d: Dictionary = Elenco.DADOS[a.id]
	match l:
		L.PALCO:
			return Transform3D(Basis.IDENTITY, POS_PALCO + Mundo.b2g(d["palco"]))
		L.SALAO:
			return Transform3D(Basis(Vector3.UP, deg_to_rad(d["giro_salao"])), POS_PALCO + Mundo.b2g(d["salao"]))
		L.OFICINA:
			return Transform3D(Basis(Vector3.UP, deg_to_rad(40)), POS_OFICINA + Mundo.b2g([-1.2, 1.0, 0]))
	var lado := 0 if l in [L.O_LONGE, L.O_PERTO, L.O_PORTA] else 1
	var z: float = {L.O_LONGE: -7.3, L.O_PERTO: -3.6, L.O_PORTA: -1.0, L.L_LONGE: -7.3, L.L_PERTO: -3.6, L.L_PORTA: -1.0}[l]
	return corr[lado].transform * Transform3D(Basis.IDENTITY, Vector3(float(d["deslocamento"]), 0, z))


func _montar_cameras() -> void:
	var c0 := corr[0].transform
	var c1 := corr[1].transform
	cams = [
		{"id": "1A", "nome": "PALCO", "de": POS_PALCO + Mundo.b2g([0, -4.6, 2.6]), "para": POS_PALCO + Mundo.b2g([0, 3.5, 1.2]), "l": [L.PALCO]},
		{"id": "1B", "nome": "SALÃO", "de": POS_PALCO + Mundo.b2g([5.3, 4.4, 3.0]), "para": POS_PALCO + Mundo.b2g([-1, -2, 0.8]), "l": [L.SALAO]},
		{"id": "2A", "nome": "CORREDOR OESTE", "curto": "CORR. O.", "de": c0 * Mundo.b2g([0.95, 0.5, 2.55]), "para": c0 * Mundo.b2g([-0.3, 8.0, 0.9]), "l": [L.O_LONGE, L.O_PERTO]},
		{"id": "2B", "nome": "PORTA OESTE", "curto": "PORTA O.", "de": c0 * Mundo.b2g([-0.95, 3.2, 2.5]), "para": c0 * Mundo.b2g([0.3, 0.3, 0.8]), "l": [L.O_PORTA]},
		{"id": "3A", "nome": "CORREDOR LESTE", "curto": "CORR. L.", "de": c1 * Mundo.b2g([0.95, 0.5, 2.55]), "para": c1 * Mundo.b2g([-0.3, 8.0, 0.9]), "l": [L.L_LONGE, L.L_PERTO]},
		{"id": "3B", "nome": "PORTA LESTE", "curto": "PORTA L.", "de": c1 * Mundo.b2g([-0.95, 3.2, 2.5]), "para": c1 * Mundo.b2g([0.3, 0.3, 0.8]), "l": [L.L_PORTA]},
		{"id": "4", "nome": "OFICINA", "de": POS_OFICINA + Mundo.b2g([2.8, -2.5, 2.0]), "para": POS_OFICINA + Mundo.b2g([-1.5, 2, 1.0]), "l": [L.OFICINA]},
	]
	vp_cam = SubViewport.new()
	vp_cam.size = Vector2i(800, 450)
	vp_cam.world_3d = get_viewport().world_3d
	vp_cam.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp_cam)
	cam_seg = Camera3D.new()
	cam_seg.fov = 70.0
	vp_cam.add_child(cam_seg)


# ============================================================================== HUD
func _montar_hud() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 1
	add_child(camada)
	hud = AreaSegura.new()
	camada.add_child(hud)
	painel_hora = Tema.visor("", 40)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", -14)
	painel_hora.remove_child(painel_hora.get_child(0))
	painel_hora.add_child(vb)
	lb_hora = Tema.rotulo("00:00", 86, Tema.FOSFORO)
	lb_noite = Tema.rotulo("NOITE %d" % Jogo.noite, 36, Tema.AMBAR)
	vb.add_child(lb_hora)
	vb.add_child(lb_noite)
	hud.add_child(painel_hora)
	painel_energia = Tema.visor("", 40)
	var ve := VBoxContainer.new()
	ve.add_theme_constant_override("separation", 6)
	painel_energia.remove_child(painel_energia.get_child(0))
	painel_energia.add_child(ve)
	lb_energia = Tema.rotulo("ENERGIA 100%", 50, Tema.FOSFORO)
	ve.add_child(lb_energia)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	ve.add_child(hb)
	for i in 5:
		var b := ColorRect.new()
		b.custom_minimum_size = Vector2(34, 22)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(b)
		barras.append(b)
	hud.add_child(painel_energia)
	for i in 2:
		var lado := "ESQ." if i == 0 else "DIR."
		var bp := _botao("PORTA\n" + lado, "porta", 38)
		bp.name = "porta_" + lado
		bp.apertado.connect(_alternar_porta.bind(i))
		bt_porta.append(bp)
		var bl := _botao("LUZ", "luz", 40)
		bl.name = "luz_" + lado
		bl.cor_ativo = Tema.AMBAR
		bl.apertado.connect(_alternar_luz.bind(i))
		bt_luz.append(bl)
	hud.resized.connect(_layout_hud)
	_layout_hud()


func _botao(txt: String, icone: String, tam := 40) -> BotaoFita:
	var b := BotaoFita.new()
	b.texto = txt
	b.tam_fonte = tam
	b.icone = load("res://assets/ui/icones/%s.svg" % icone)
	hud.add_child(b)
	return b


func _layout_hud() -> void:
	var s := hud.size
	var retrato := s.x < s.y
	painel_hora.position = Vector2(0, 0)
	painel_energia.reset_size()
	painel_energia.position = Vector2(s.x - painel_energia.size.x, 0)
	var bw := 212.0
	var lw := 180.0
	var h := 136.0
	if retrato:
		var y := s.y - 150 - 160
		bw = (s.x - 3 * 12.0) / 4.0
		lw = bw
		bt_porta[0].position = Vector2(0, y)
		bt_luz[0].position = Vector2(bw + 12, y)
		bt_luz[1].position = Vector2(2 * (bw + 12), y)
		bt_porta[1].position = Vector2(3 * (bw + 12), y)
	else:
		bt_porta[0].position = Vector2(0, s.y - h)
		bt_luz[0].position = Vector2(bw + 14, s.y - h)
		bt_luz[1].position = Vector2(s.x - bw - lw - 14, s.y - h)
		bt_porta[1].position = Vector2(s.x - bw, s.y - h)
	for i in 2:
		bt_porta[i].size = Vector2(bw, h)
		bt_luz[i].size = Vector2(lw, h)


func _montar_topo() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 3
	add_child(camada)
	flash = ColorRect.new()
	flash.color = Color(Tema.FLASH, 0.0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(flash)
	topo = AreaSegura.new()
	camada.add_child(topo)
	bt_cams = BotaoFita.new()
	bt_cams.name = "cameras"
	bt_cams.texto = "CÂMERAS"
	bt_cams.tam_fonte = 46
	bt_cams.inclinacao = -1.2
	bt_cams.icone = load("res://assets/ui/icones/camera.svg")
	bt_cams.apertado.connect(_alternar_tablet)
	topo.add_child(bt_cams)
	alerta = Tema.etiqueta("TRAVA SOLTANDO!", 44, 1.5, Color("f0b3a5"))
	alerta.visible = false
	topo.add_child(alerta)
	bt_rebobinar = BotaoFita.new()
	bt_rebobinar.name = "rebobinar"
	bt_rebobinar.texto = "REBOBINAR"
	bt_rebobinar.tam_fonte = 50
	bt_rebobinar.cor_fita = Color("e7b6a4")
	bt_rebobinar.icone = load("res://assets/ui/icones/mola.svg")
	bt_rebobinar.visible = false
	bt_rebobinar.apertado.connect(_abrir_minijogo)
	topo.add_child(bt_rebobinar)
	minijogo = MinijogoRebobinar.new()
	minijogo.visible = false
	minijogo.vel = 150.0 + (Jogo.noite - 1) * 14.0
	topo.add_child(minijogo)
	minijogo.terminou.connect(_fim_minijogo)
	topo.resized.connect(_layout_topo)
	_layout_topo()


func _layout_topo() -> void:
	var s := topo.size
	var retrato := s.x < s.y
	if retrato:
		bt_cams.size = Vector2(s.x - 40, 140)
		bt_cams.position = Vector2(20, s.y - 140)
	else:
		bt_cams.size = Vector2(minf(400.0, s.x - 2 * (212 + 180 + 14) - 40), 128)
		bt_cams.position = Vector2((s.x - bt_cams.size.x) / 2, s.y - 128)
	alerta.reset_size()
	alerta.position = Vector2((s.x - alerta.size.x) / 2, 150 if not retrato else 230)
	bt_rebobinar.size = Vector2(380, 160)
	bt_rebobinar.position = Vector2((s.x - 380) / 2, alerta.position.y + 110)
	minijogo.position = Vector2.ZERO
	minijogo.size = Vector2(s.x, s.y - 150)


func _atualizar_hud() -> void:
	var h := int(t_noite / Jogo.SEGUNDOS_POR_HORA)
	var m := int(fmod(t_noite, Jogo.SEGUNDOS_POR_HORA) / Jogo.SEGUNDOS_POR_HORA * 60.0)
	lb_hora.text = "%02d:%02d" % [mini(h, 6), m if h < 6 else 0]
	if tablet_aberto:
		var sec := int(fmod(t_noite, Jogo.SEGUNDOS_POR_HORA / 60.0) / (Jogo.SEGUNDOS_POR_HORA / 60.0) * 60.0)
		lb_data.text = "%s  %02d:%02d:%02d" % [_data(), mini(h, 6), m, sec]
		lb_rec.visible = fmod(t_noite, 1.2) < 0.8
	lb_energia.text = "ENERGIA %d%%" % ceili(energia)
	var baixa := energia < 20.0
	lb_energia.add_theme_color_override("font_color", Tema.PERIGO if baixa and fmod(t_noite, 1.0) < 0.6 else Tema.FOSFORO)
	var uso := _uso()
	for i in barras.size():
		barras[i].color = (Tema.PERIGO if i >= 3 else Tema.FOSFORO) if i < uso else Tema.FOSFORO_ESC
	for i in 2:
		bt_porta[i].ativo = porta[i]
		bt_luz[i].ativo = luz[i]


func _uso() -> int:
	return 1 + int(porta[0]) + int(porta[1]) + int(luz[0]) + int(luz[1]) + int(tablet_aberto)


func _cartao_noite() -> void:
	## Abertura: tela preta com "NOITE N" e a data, some em 2,5 s.
	var camada := CanvasLayer.new()
	camada.layer = 9
	add_child(camada)
	cartao = ColorRect.new()
	(cartao as ColorRect).color = Tema.FUNDO
	cartao.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cartao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(cartao)
	var a := AreaSegura.new()
	cartao.add_child(a)
	var t := Tema.rotulo("NOITE %d" % Jogo.noite, 150, Tema.AMBAR)
	var d := Tema.rotulo("%s  ·  00:00" % _data(), 54, Tema.FOSFORO)
	a.add_child(t)
	a.add_child(d)
	var lay := func():
		t.position = Vector2(a.size.x / 2 - 260, a.size.y / 2 - 140)
		d.position = Vector2(a.size.x / 2 - 210, a.size.y / 2 + 40)
	a.resized.connect(lay)
	lay.call()
	var tw := create_tween()
	tw.tween_interval(1.8)
	tw.tween_property(cartao, "modulate:a", 0.0, 0.7)
	tw.tween_callback(camada.queue_free)


# ============================================================================== tablet
func _montar_tablet() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 2
	add_child(camada)
	tablet = Control.new()
	tablet.set_anchors_preset(Control.PRESET_FULL_RECT)
	tablet.mouse_filter = Control.MOUSE_FILTER_STOP
	tablet.set_meta("bloqueio", true)
	tablet.visible = false
	camada.add_child(tablet)
	var fundo := ColorRect.new()
	fundo.color = Tema.FUNDO
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tablet.add_child(fundo)
	tablet_area = AreaSegura.new()
	tablet.add_child(tablet_area)
	moldura = Panel.new()
	moldura.add_theme_stylebox_override("panel", Tema.moldura_crt())
	moldura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tablet_area.add_child(moldura)
	tela_cam = TextureRect.new()
	tela_cam.texture = vp_cam.get_texture()
	tela_cam.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tela_cam.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tela_cam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat_crt = ShaderMaterial.new()
	mat_crt.shader = load("res://assets/shaders/crt.gdshader")
	mat_crt.set_shader_parameter("brilho", 2.3)
	tela_cam.material = mat_crt
	moldura.add_child(tela_cam)
	lb_cam = Tema.rotulo("", 50, Tema.FOSFORO)
	lb_rec = Tema.rotulo("● REC", 44, Tema.PERIGO)
	lb_data = Tema.rotulo("", 36, Tema.FOSFORO)
	lb_sinal = Tema.rotulo("SEM SINAL", 70, Tema.AMBAR)
	lb_sinal.visible = false
	for l in [lb_cam, lb_rec, lb_data, lb_sinal]:
		moldura.add_child(l)
	var marca := Tema.rotulo("SEG-8  ·  VIGILÂNCIA", 26, Color("8c8577"))
	marca.name = "marca"
	moldura.add_child(marca)
	for i in cams.size():
		var b := BotaoFita.new()
		b.name = "cam_" + cams[i]["id"]
		b.texto = "%s\n%s" % [cams[i]["id"], cams[i].get("curto", cams[i]["nome"])]
		b.tam_fonte = 32
		b.inclinacao = [-1.1, 0.9, 0.7, -0.8, -0.6, 1.0, 0.8][i]
		b.cor_ativo = Tema.FOSFORO
		b.apertado.connect(_ver_cam.bind(i))
		tablet_area.add_child(b)
		bts_mapa.append(b)
	tablet_area.resized.connect(_layout_tablet)
	_layout_tablet()


func _layout_tablet() -> void:
	var s := tablet_area.size
	var retrato := s.x < s.y
	var baixo := 190.0
	var mapa: Rect2
	if retrato:
		moldura.position = Vector2(0, 0)
		moldura.size = Vector2(s.x, s.x * 0.62)
		mapa = Rect2(0, moldura.size.y + 20, s.x, s.y - moldura.size.y - 20 - baixo)
	else:
		moldura.position = Vector2(0, 0)
		moldura.size = Vector2(s.x * 0.62, s.y - baixo)
		mapa = Rect2(moldura.size.x + 22, 0, s.x - moldura.size.x - 22, s.y - baixo)
	tela_cam.position = Vector2(28, 28)
	tela_cam.size = moldura.size - Vector2(56, 74)
	lb_cam.position = Vector2(54, 40)
	lb_rec.position = Vector2(tela_cam.size.x - 120, 40)
	lb_data.position = Vector2(54, tela_cam.size.y - 30)
	lb_sinal.position = tela_cam.position + tela_cam.size / 2 - Vector2(150, 40)
	var marca := moldura.get_node("marca") as Label
	marca.position = Vector2(moldura.size.x / 2 - 120, moldura.size.y - 42)
	var gap := 22.0
	var cols := 2
	for c in [2, 3, 4]:
		cols = c
		var ln := ceili(cams.size() / float(c))
		if ln * Jogo.TOQUE_MIN + (ln - 1) * gap <= mapa.size.y:
			break
	var linhas := ceili(cams.size() / float(cols))
	var bw := (mapa.size.x - gap * (cols - 1)) / cols
	var bh := maxf(Jogo.TOQUE_MIN, (mapa.size.y - gap * (linhas - 1)) / linhas)
	for i in bts_mapa.size():
		bts_mapa[i].size = Vector2(bw, bh)
		bts_mapa[i].position = mapa.position + Vector2((i % cols) * (bw + gap), (i / cols) * (bh + gap))


func _alternar_tablet() -> void:
	if fim or apagao:
		return
	tablet_aberto = not tablet_aberto
	tablet.visible = tablet_aberto
	hud.visible = not tablet_aberto
	get_viewport().disable_3d = tablet_aberto
	vp_cam.render_target_update_mode = SubViewport.UPDATE_ALWAYS if tablet_aberto else SubViewport.UPDATE_DISABLED
	bt_cams.texto = "FECHAR" if tablet_aberto else "CÂMERAS"
	Jogo.som("ui_tablet_abrir", 0.0)
	if tablet_aberto:
		_ver_cam(cam_atual, false)
	_atualizar_hud()


func _ver_cam(i: int, com_som := true) -> void:
	cam_atual = i
	cam_seg.global_transform = Mundo.olhar(cams[i]["de"], cams[i]["para"])
	lb_cam.text = "CAM %s · %s" % [cams[i]["id"], cams[i]["nome"]]
	for k in bts_mapa.size():
		bts_mapa[k].ativo = k == i
	_estatica(0.35)
	if com_som:
		Jogo.som("estatica_camera", -6.0)


func _estatica(forca: float) -> void:
	var tw := create_tween().set_parallel(true)
	mat_crt.set_shader_parameter("salto", forca * 0.6)
	mat_crt.set_shader_parameter("ruido", 0.6)
	tw.tween_method(func(v): mat_crt.set_shader_parameter("salto", v), forca * 0.6, 0.0, 0.25)
	tw.tween_method(func(v): mat_crt.set_shader_parameter("ruido", v), 0.6, 0.07, 0.35)


func _vendo_palco() -> bool:
	return tablet_aberto and cam_atual == 0


# ============================================================================== ações
func _alternar_porta(i: int) -> void:
	if fim or apagao:
		return
	porta[i] = not porta[i]
	var tw := create_tween()
	tw.tween_property(portas[i], "position:y", 0.0 if porta[i] else PORTA_ABERTA_Y, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN if porta[i] else Tween.EASE_OUT)
	if porta[i]:
		tw.tween_callback(func(): Jogo.som("porta_batendo", -2.0); Jogo.vibrar(45, 0.9))
	else:
		Jogo.som("servo_girando", -8.0, 0.2)
	_atualizar_hud()


func _alternar_luz(i: int) -> void:
	if fim or apagao:
		return
	luz[i] = not luz[i]
	t_luz[i] = 5.0
	luzes_porta[i].light_energy = 2.6 if luz[i] else 0.0
	if luz[i]:
		Jogo.som("luz_corredor", -4.0)
		for a in anims:
			if a.lugar == (L.O_PORTA if i == 0 else L.L_PORTA) and not porta[i]:
				_ve_na_porta(a, i)
	_atualizar_hud()


func _ve_na_porta(a: Anim, i: int) -> void:
	if a.visto[i]:
		return
	a.visto[i] = true
	a.som.stream = Jogo.variacao("cabrita_cantarolar" if a.id == "cabrita" else "servo_girando")
	a.som.play()
	Jogo.vibrar(60, 0.6)


# ============================================================================== IA
func _mover(a: Anim, novo: int, silencioso := false) -> void:
	var antigo := a.lugar
	a.lugar = novo
	a.no.global_transform = lugar_xf(a, novo)
	a.visto = [false, false]
	a.t_ataque = TEMPO_NA_PORTA[a.id] if novo in [L.O_PORTA, L.L_PORTA] else -1.0
	if silencioso:
		return
	var corredor := novo in [L.O_LONGE, L.O_PERTO, L.O_PORTA, L.L_LONGE, L.L_PERTO, L.L_PORTA]
	if corredor:
		match a.id:
			"tamborim":
				a.som.stream = Jogo.variacao("tamborilar")
				a.som.play()
			"cabrita":
				a.som.stream = Jogo.variacao("cabrita_cantarolar")
				a.som.play()
			"dentuco":
				a.som.stream = Jogo.stream("risada_mecanica")
				a.som.play()
			_:
				for k in 3:
					get_tree().create_timer(k * 0.42).timeout.connect(func():
						if is_instance_valid(a.som):
							a.som.stream = Jogo.variacao("passo_metal")
							a.som.play())
	if tablet_aberto and (antigo in cams[cam_atual]["l"] or novo in cams[cam_atual]["l"]):
		_sem_sinal()
	var i := 0 if novo == L.O_PORTA else (1 if novo == L.L_PORTA else -1)
	if i >= 0 and luz[i] and not porta[i]:
		_ve_na_porta(a, i)


func _sem_sinal() -> void:
	Jogo.som("estatica_camera", -2.0)
	_estatica(1.0)
	lb_sinal.visible = true
	mat_crt.set_shader_parameter("apagado", 1.0)
	await get_tree().create_timer(1.4).timeout
	lb_sinal.visible = false
	mat_crt.set_shader_parameter("apagado", 0.0)


func _avancar(a: Anim) -> void:
	if a.id == "dentuco":
		if a.lugar == L.PALCO:
			Jogo.som("dentuco_puf", -6.0)
			_mover(a, L.O_PORTA if randf() < 0.5 else L.L_PORTA)
		return
	match a.lugar:
		L.PALCO:
			_mover(a, L.SALAO)
		L.SALAO:
			match a.id:
				"tamborim":
					_mover(a, L.L_LONGE)
				"cabrita":
					_mover(a, L.O_LONGE)
				_:
					var r := randf()
					_mover(a, L.OFICINA if r < 0.25 else (L.O_LONGE if r < 0.62 else L.L_LONGE))
		L.OFICINA:
			_mover(a, L.O_LONGE if randf() < 0.5 else L.L_LONGE)
		L.O_LONGE:
			_mover(a, L.O_PERTO)
		L.O_PERTO:
			_mover(a, L.O_PORTA)
		L.L_LONGE:
			_mover(a, L.L_PERTO)
		L.L_PERTO:
			_mover(a, L.L_PORTA)


func _voltar(a: Anim) -> void:
	if a.id == "dentuco":
		Jogo.som("dentuco_puf", -4.0)
		_mover(a, L.PALCO, true)
	else:
		_mover(a, L.SALAO, true)


# ============================================================================== laço
func _process(dt: float) -> void:
	if helice:
		helice.rotate_object_local(Vector3.FORWARD, dt * (0.0 if apagao else 14.0))
	yaw = lerp_angle(yaw, yaw_alvo, minf(1.0, dt * 10.0))
	var vs := get_viewport().get_visible_rect().size
	cam.keep_aspect = Camera3D.KEEP_WIDTH if vs.x < vs.y else Camera3D.KEEP_HEIGHT
	cam.fov = 82.0 if vs.x < vs.y else 64.0
	cam.rotation = Vector3(-0.08, yaw, 0)
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - dt)
		cam.h_offset = randf_range(-1, 1) * 0.06 * _shake
		cam.v_offset = randf_range(-1, 1) * 0.06 * _shake
	if fim:
		return
	t_noite += dt
	if t_noite >= 6.0 * Jogo.SEGUNDOS_POR_HORA:
		_amanhecer()
		return
	_pisca(dt)
	if traje:
		_t_traje -= dt
		if _t_traje <= 0.0 and not (tablet_aberto and cam_atual == 6):
			_t_traje = randf_range(25.0, 45.0)
			_pose_do_traje((_pose_traje + 1) % POSES_TRAJE.size())
	if apagao:
		_atualizar_hud()
		return
	energia = maxf(0.0, energia - dt * (float(cfg["dreno"]) + DRENO_POR_USO * (_uso() - 1)))
	if energia <= 0.0:
		_apagao()
	for i in 2:
		if luz[i]:
			t_luz[i] -= dt
			luzes_porta[i].light_energy = 2.6 * (0.85 + 0.15 * sin(t_noite * 37.0))
			if t_luz[i] <= 0.0:
				_alternar_luz(i)
	t_sem_ver_palco = 0.0 if _vendo_palco() else t_sem_ver_palco + dt
	for a in anims:
		a.t_ia += dt
		if a.nivel > 0 and a.t_ia >= INTERVALO[a.id]:
			a.t_ia = 0.0
			var pode := true
			if a.id == "dentuco":
				pode = a.lugar == L.PALCO and t_sem_ver_palco >= PACIENCIA_DENTUCO.get(Jogo.noite, 40.0)
			if pode and randi() % 20 < a.nivel:
				_avancar(a)
		if a.t_ataque > 0.0:
			a.t_ataque -= dt
			if a.t_ataque <= 0.0:
				var i := 0 if a.lugar == L.O_PORTA else 1
				if porta[i]:
					Jogo.som("porta_batendo", 2.0, 0.0)
					Jogo.vibrar(90, 1.0)
					_voltar(a)
				else:
					_susto(a)
					return
	if not mola_ativa and not horas_mola.is_empty() and t_noite >= horas_mola[0]:
		horas_mola.pop_front()
		_mola_evento()
	if mola_ativa and not minijogo.visible:
		t_mola -= dt
		alerta.modulate.a = 0.82 + 0.18 * sin(t_noite * 12.0)
		alerta.rotation_degrees = 1.5 + sin(t_noite * 31.0) * 0.8
		if t_mola <= 0.0:
			_mola_falhou()
	_atualizar_hud()


func _pisca(dt: float) -> void:
	_t_pisca -= dt
	if _t_pisca > 0.0 or apagao:
		return
	_t_pisca = randf_range(2.5, 7.0) / (1.0 + (Jogo.noite - 1) * 0.15)
	var alvo := corr[randi() % 2]
	var tw := create_tween()
	for k in randi_range(2, 4):
		tw.tween_callback(Mundo.energia.bind(alvo, 0.08))
		tw.tween_interval(randf_range(0.03, 0.08))
		tw.tween_callback(Mundo.energia.bind(alvo, ENERGIA_SALA["corredor"]))
		tw.tween_interval(randf_range(0.04, 0.12))


func _unhandled_input(e: InputEvent) -> void:
	if fim or tablet_aberto or minijogo.visible:
		return
	if e is InputEventScreenDrag:
		yaw_alvo = clampf(yaw_alvo + (e as InputEventScreenDrag).relative.x * 0.0042 / hud.k, -YAW_MAX, YAW_MAX)


# ============================================================================== trava de mola
func _ativos() -> Array[Anim]:
	var out: Array[Anim] = []
	for a in anims:
		if a.nivel > 0:
			out.append(a)
	return out


func _mola_evento() -> void:
	var lista := _ativos()
	if lista.is_empty():
		return
	mola_de = lista.pick_random()
	mola_ativa = true
	t_mola = 9.0
	(alerta.get_child(0) as Label).text = "TRAVA DO %s SOLTANDO!" % Elenco.nome(mola_de.id) if mola_de.id != "cabrita" else "TRAVA DA DONA CABRITA SOLTANDO!"
	alerta.visible = true
	bt_rebobinar.visible = true
	Jogo.som("mola_disparando", 0.0)
	Jogo.vibrar(140, 1.0)
	_layout_topo()


func _abrir_minijogo() -> void:
	if tablet_aberto:
		_alternar_tablet()
	bt_rebobinar.visible = false
	alerta.visible = false
	minijogo.abrir()


func _fim_minijogo(ok: bool) -> void:
	mola_ativa = false
	if ok:
		Jogo.som("servo_girando", -4.0)
	else:
		_mola_falhou()


func _mola_falhou() -> void:
	mola_ativa = false
	alerta.visible = false
	bt_rebobinar.visible = false
	Jogo.som("mola_disparando", 3.0)
	Jogo.vibrar(320, 1.0)
	_shake = 0.4
	energia = maxf(0.0, energia - 6.0)
	if mola_de:
		if mola_de.id == "dentuco" and mola_de.lugar == L.PALCO:
			_avancar(mola_de)
		elif mola_de.id != "dentuco":
			_avancar(mola_de)


# ============================================================================== apagão, susto, fim
func _apagao() -> void:
	apagao = true
	Jogo.som("energia_queda", 0.0)
	Jogo.vibrar(200, 0.8)
	if tablet_aberto:
		_alternar_tablet()
	for i in 2:
		if porta[i]:
			porta[i] = false
			create_tween().tween_property(portas[i], "position:y", PORTA_ABERTA_Y, 0.6)
		luz[i] = false
		luzes_porta[i].light_energy = 0.0
	for l in luzes_fixas:
		l.visible = false
	for n in [escritorio, corr[0], corr[1], palco, oficina_env]:
		var tw := create_tween()
		tw.tween_method(func(v): Mundo.energia(n, v), 0.5, 0.012, 1.2)
	for b in bt_porta + bt_luz + [bt_cams]:
		b.desativado = true
	amb.stop()
	alerta.visible = false
	bt_rebobinar.visible = false
	await get_tree().create_timer(5.0).timeout
	if fim:
		return
	var a := anims[0]
	_mover(a, L.O_PORTA, true)
	a.t_ataque = -1.0
	Mundo.brilho(a.corpo, 7.0)
	caixinha.global_position = a.no.global_position + Vector3(0, 1.5, 0)
	caixinha.play()
	await get_tree().create_timer(randf_range(12.0, 18.0)).timeout
	if not fim:
		_susto(a)


func _susto(a: Anim) -> void:
	if fim:
		return
	fim = true
	if tablet_aberto:
		tablet.visible = false
		get_viewport().disable_3d = false
	hud.visible = false
	minijogo.visible = false
	bt_cams.visible = false
	alerta.visible = false
	bt_rebobinar.visible = false
	caixinha.stop()
	var xf := cam.global_transform
	var frente := -xf.basis.z
	frente.y = 0.0
	frente = frente.normalized()
	var base := Basis.looking_at(frente, Vector3.UP)
	var cabeca_y: float = Mundo.rig(a.id)["cabeca"][2]
	var alt := xf.origin.y - cabeca_y - 0.12
	a.no.global_transform = Transform3D(base, xf.origin + frente * 1.9 + Vector3(0, alt - xf.origin.y, 0))
	for n in [escritorio, corr[0], corr[1]]:
		Mundo.energia(n, 0.18)
	Mundo.brilho(a.corpo, 9.0)
	var l := Mundo.luz(self, xf.origin + frente * 0.35 + Vector3(0, -0.75, 0), 4.5, 3.5, Color("ffa47a"))
	var tw := create_tween().set_parallel(true)
	tw.tween_property(a.no, "global_position", xf.origin + frente * (0.95 if a.id != "dentuco" else 1.25) + Vector3(0, alt - xf.origin.y, 0), 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(a.pivo, "rotation:x", 0.75, 0.12)
	tw.tween_property(flash, "color:a", 0.0, 0.5).from(0.85)
	_shake = 1.2
	Jogo.som("grito_jumpscare", 3.0, 0.0)
	Jogo.vibrar(450, 1.0)
	get_tree().create_timer(0.55).timeout.connect(func(): Jogo.vibrar(600, 1.0))
	await get_tree().create_timer(1.7).timeout
	l.queue_free()
	_tela_fim(false)


func _amanhecer() -> void:
	if fim:
		return
	fim = true
	caixinha.stop()
	Jogo.som("sino_seis_horas", 0.0, 0.0)
	Jogo.vibrar(80, 0.6)
	if tablet_aberto:
		tablet.visible = false
		get_viewport().disable_3d = false
	minijogo.visible = false
	alerta.visible = false
	bt_rebobinar.visible = false
	bt_cams.visible = false
	t_noite = 6.0 * Jogo.SEGUNDOS_POR_HORA
	_atualizar_hud()
	lb_hora.add_theme_color_override("font_color", Tema.AMBAR)
	await get_tree().create_timer(2.6).timeout
	_tela_fim(true)


func _tela_fim(venceu: bool) -> void:
	hud.visible = false
	bt_cams.visible = false
	camada_fim = CanvasLayer.new()
	camada_fim.layer = 10
	add_child(camada_fim)
	if venceu:
		var r := Recorte.new()
		r.numero = Jogo.noite
		r.texto_botao = "NOITE FINAL" if Jogo.noite >= 5 else "DIA %d" % (Jogo.noite + 1)
		camada_fim.add_child(r)
		r.fechado.connect(func(): Jogo.avancar_noite())
		return
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_STOP
	raiz.set_meta("bloqueio", true)
	camada_fim.add_child(raiz)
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
	var a := AreaSegura.new()
	raiz.add_child(a)
	var t := Tema.rotulo("FIM DO TURNO", 120, Tema.AMBAR)
	a.add_child(t)
	var sub := Tema.rotulo("NOITE %d  ·  %s" % [Jogo.noite, lb_hora.text], 44, Tema.FOSFORO)
	a.add_child(sub)
	var b1 := BotaoFita.new()
	b1.name = "tentar"
	b1.texto = "TENTAR\nDE NOVO"
	b1.tam_fonte = 46
	b1.apertado.connect(func(): Jogo.ir("noite"))
	a.add_child(b1)
	var b2 := BotaoFita.new()
	b2.name = "menu"
	b2.texto = "MENU"
	b2.tam_fonte = 46
	b2.apertado.connect(func(): Jogo.ir("menu"))
	a.add_child(b2)
	var lay := func():
		var s := a.size
		t.position = Vector2(s.x / 2 - 300, s.y * 0.18)
		sub.position = Vector2(s.x / 2 - 170, s.y * 0.18 + 140)
		b1.size = Vector2(340, 150)
		b2.size = Vector2(260, 150)
		b1.position = Vector2(s.x / 2 - 330, s.y - 200)
		b2.position = Vector2(s.x / 2 + 40, s.y - 200)
	a.resized.connect(lay)
	lay.call()


# ============================================================================== prints (Movie Maker)
func _anim(id: String) -> Anim:
	for a in anims:
		if a.id == id:
			return a
	return null


func _estado_captura(estado: String) -> void:
	if estado != "mola":
		horas_mola.clear()
	match estado:
		"hud":
			t_noite = 3.23 * Jogo.SEGUNDOS_POR_HORA
			energia = 47.0
			_alternar_porta(1)
			portas[1].position.y = 0.0
		"porta":
			t_noite = 4.1 * Jogo.SEGUNDOS_POR_HORA
			energia = 22.0
			var a := _anim("cabrita") if _anim("cabrita") else anims[0]
			_mover(a, L.O_PORTA, true)
			a.t_ataque = 99.0
			yaw_alvo = 1.05
			yaw = 1.05
			_alternar_luz(0)
		"tablet":
			t_noite = 2.4 * Jogo.SEGUNDOS_POR_HORA
			energia = 68.0
			_mover(anims[0], L.O_LONGE, true)
			if _anim("cabrita"):
				_mover(_anim("cabrita"), L.O_PERTO, true)
			cam_atual = int(Jogo.captura.get("cam", "2"))
			_alternar_tablet()
		"mola":
			t_noite = 1.5 * Jogo.SEGUNDOS_POR_HORA
			energia = 81.0
			horas_mola.clear()
			_mola_evento()
			_abrir_minijogo()
			minijogo.acertos = 3
			minijogo.ang = 64.0
			minijogo.vel = 0.0
			minijogo.tempo = 6.4
			minijogo._texto()
		"susto":
			t_noite = 3.6 * Jogo.SEGUNDOS_POR_HORA
			await get_tree().create_timer(1.0).timeout
			_susto(_anim(String(Jogo.captura.get("quem", "maestro"))))
			await get_tree().create_timer(0.28).timeout
			Jogo.relatorio_captura(self)
			return
		"recorte":
			t_noite = 6.0 * Jogo.SEGUNDOS_POR_HORA - 0.1
	set_process(estado != "mola" and estado != "recorte")
	if estado == "mola":
		minijogo.set_process(false)
		_atualizar_hud()
	if estado == "recorte":
		fim = true
		_tela_fim(true)
	await get_tree().create_timer(1.0).timeout
	Jogo.relatorio_captura(self)
