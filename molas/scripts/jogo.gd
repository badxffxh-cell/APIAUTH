extends Node
## Autoload "Jogo": troca de cena, sons (com variações), vibração, área segura e modo de captura (prints).

const PT := 720.0 / 390.0        ## unidades de UI por ponto no pior caso (iPhone de 390 pt de altura em paisagem)
const TOQUE_MIN := 120.0         ## 64 pt
const TOQUE_PRINCIPAL := 136.0   ## > 72 pt
const SEGUNDOS_POR_HORA := 70.0  ## 6 horas = 7 minutos de noite

var noite := 1                   ## noite/dia atual (1..5); 6 = noite final
var dia_max := 1                 ## progresso salvo (até onde o jogador já chegou)
var captura := {}                ## argumentos depois de "--": --cena=noite --estado=hud --safe=iphone
var _sons := {}
var _players: Array[AudioStreamPlayer] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			captura[kv[0]] = kv[1] if kv.size() > 1 else "1"
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	carregar()
	if captura.has("dia"):
		noite = int(captura["dia"])
	if captura.has("cena"):
		call_deferred("ir", String(captura["cena"]))


func em_captura() -> bool:
	return captura.has("cena")


func stream(nome: String) -> AudioStream:
	if not _sons.has(nome):
		var path := "res://assets/audio/%s.ogg" % nome
		_sons[nome] = load(path) if ResourceLoader.exists(path) else null
	return _sons[nome]


## Resolve "passo_metal" -> uma das variações passo_metal_v1.._vN.
func variacao(base: String) -> AudioStream:
	if stream(base) != null:
		return stream(base)
	var vars: Array[AudioStream] = []
	for i in range(1, 6):
		var s := stream("%s_v%d" % [base, i])
		if s != null:
			vars.append(s)
	return null if vars.is_empty() else vars.pick_random()


func som(base: String, volume_db := 0.0, pitch_var := 0.06) -> void:
	var s := variacao(base)
	if s == null:
		push_warning("som ausente: " + base)
		return
	var p := _livre()
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = randf_range(1.0 - pitch_var, 1.0 + pitch_var)
	p.play()


func _livre() -> AudioStreamPlayer:
	for p in _players:
		if not p.playing:
			return p
	return _players[0]


func vibrar(ms: int, forca := 1.0) -> void:
	Input.vibrate_handheld(ms, forca)


var ultimo_destino := ""


func ir(cena: String) -> void:
	ultimo_destino = cena
	if captura.has("teste"):
		return  # teste automatizado: registra o destino sem trocar de cena
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % cena)


## Quantas unidades de UI valem 1 pt no aparelho. iPhone: escala real da tela (2x/3x); prints: --escala;
## Windows/desktop: trata a menor dimensão da janela como os 390 pt de um iPhone.
func _janela(vp: Viewport) -> Vector2:
	var win := Vector2(DisplayServer.window_get_size())
	return win if win.x > 0.0 and win.y > 0.0 else vp.get_visible_rect().size  # headless/testes: sem janela


func unidades_por_pt(vp: Viewport) -> float:
	var vis := vp.get_visible_rect().size
	var win := _janela(vp)
	var esc := float(captura.get("escala", "0"))
	if esc <= 0.0 and OS.has_feature("mobile"):
		esc = DisplayServer.screen_get_scale()
	if esc <= 0.0:
		return minf(vis.x, vis.y) / 390.0
	return vis.x / win.x * esc


## Fator para manter o tamanho físico do HUD (alvos >= 64 pt) quando a tela fica em pé.
func escala_ui(vp: Viewport) -> float:
	return maxf(1.0, unidades_por_pt(vp) / PT)


## Área segura em unidades de UI (stretch canvas_items/expand). No iPhone vem do sistema (notch / Dynamic Island).
func area_segura(vp: Viewport) -> Rect2:
	var vis := vp.get_visible_rect()
	var win := _janela(vp)
	var esc := vis.size / win
	var px := Rect2(Vector2.ZERO, win)
	if captura.get("safe", "") == "iphone":
		# Emulação para os prints: iPhone 12–15 (3x). Paisagem: 47 pt nas laterais e 21 pt embaixo; retrato: 47/34 pt.
		var s := win.y / 390.0 if win.x > win.y else win.x / 390.0
		if win.x > win.y:
			px = Rect2(47 * s, 0, win.x - 94 * s, win.y - 21 * s)
		else:
			px = Rect2(0, 47 * s, win.x, win.y - 81 * s)
	elif OS.has_feature("mobile"):
		px = Rect2(DisplayServer.get_display_safe_area())
	return Rect2(px.position * esc, px.size * esc)


## Relatório dos prints: draw calls do quadro, área segura e todos os alvos de toque em pt (escala do aparelho).
func relatorio_captura(raiz: Node, extra := {}) -> void:
	if not captura.has("dump"):
		return
	var vp := get_viewport()
	var vis := vp.get_visible_rect()
	var win := Vector2(DisplayServer.window_get_size())
	var esc := win / vis.size
	var escala_aparelho := float(captura.get("escala", "3"))
	var alvos := []
	for b in _botoes(raiz):
		var c := b as Control
		var xf := c.get_global_transform()
		var cantos := [xf * Vector2.ZERO, xf * Vector2(c.size.x, 0), xf * c.size, xf * Vector2(0, c.size.y)]
		var r := Rect2(cantos[0], Vector2.ZERO)
		for p in cantos:
			r = r.expand(p)
		alvos.append({"nome": (b as Control).name, "texto": b.get("texto") if b is BotaoFita else "",
			"px": [r.position.x * esc.x, r.position.y * esc.y, r.size.x * esc.x, r.size.y * esc.y],
			"pt": [r.size.x * esc.x / escala_aparelho, r.size.y * esc.y / escala_aparelho]})
	var s := area_segura(vp)
	var info := {"cena": captura.get("cena"), "estado": captura.get("estado", ""), "janela": [win.x, win.y],
		"draw_calls": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"objetos": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		"primitivas": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		"area_segura_px": [s.position.x * esc.x, s.position.y * esc.y, s.size.x * esc.x, s.size.y * esc.y],
		"alvos": alvos, "renderer": RenderingServer.get_current_rendering_method()}
	info.merge(extra)
	var f := FileAccess.open(String(captura["dump"]), FileAccess.WRITE)
	f.store_string(JSON.stringify(info, "  "))
	f.close()
	print("[captura] ", captura.get("cena"), " ", captura.get("estado", ""), " draw_calls=", info["draw_calls"])


func _botoes(n: Node) -> Array:
	var out := []
	if n is Control and (n as Control).visible and (n as Control).is_visible_in_tree() \
			and (n as Control).mouse_filter == Control.MOUSE_FILTER_STOP and not n.has_meta("bloqueio"):
		out.append(n)
	for c in n.get_children():
		out.append_array(_botoes(c))
	return out


# ------------------------------------------------------------------------------------------ progresso
const ARQ_SAVE := "user://molas.cfg"


func carregar() -> void:
	var c := ConfigFile.new()
	if c.load(ARQ_SAVE) == OK:
		dia_max = int(c.get_value("progresso", "dia_max", 1))
		noite = clampi(int(c.get_value("progresso", "dia", 1)), 1, 6)


func salvar() -> void:
	if em_captura() or captura.has("teste"):
		return
	var c := ConfigFile.new()
	c.set_value("progresso", "dia", noite)
	c.set_value("progresso", "dia_max", dia_max)
	c.save(ARQ_SAVE)


func novo_jogo() -> void:
	noite = 1
	salvar()
	ir("oficina")


## Depois de vencer a noite N: dia N+1 na oficina; depois da noite 5, a noite final.
func avancar_noite() -> void:
	noite += 1
	dia_max = maxi(dia_max, noite)
	salvar()
	ir("final" if noite > 5 else "oficina")
