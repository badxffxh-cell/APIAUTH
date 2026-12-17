class_name Tema
## Direção de arte da UI (brief em assets_src/ui/BRIEF.md):
## 1) sala de segurança/oficina de lanchonete, 1985  2) informação = monitor CRT de segurança; ação = fita crepe
## escrita a marcador  3) paleta abaixo  4) VT323 (display) + Permanent Marker (fitas) + Old Standard (jornais)
## 5) fita afunda e desentorta no toque, som de clique CRT + vibração curta; alertas tremem.

const FUNDO := Color("0b0d0c")
const FOSFORO := Color("7dff9a")
const FOSFORO_ESC := Color("1f4a2c")
const AMBAR := Color("ffb347")
const FITA := Color("d9c58f")
const TINTA := Color("1c1a17")
const PERIGO := Color("e0412f")
const FLASH := Color("fff1d0")
const MOLDURA := Color("2b2824")

static var _cache := {}


static func fonte(nome: String) -> Font:
	if not _cache.has(nome):
		var path := {"crt": "VT323-Regular.ttf", "marcador": "PermanentMarker-Regular.ttf",
				"jornal": "OldStandard-Regular.ttf", "jornal_negrito": "OldStandard-Bold.ttf"}[nome] as String
		_cache[nome] = load("res://assets/fonts/" + path)
	return _cache[nome]


static func fita_box(cor := FITA) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load("res://assets/ui/fita_crepe.png")
	sb.texture_margin_left = 30
	sb.texture_margin_right = 30
	sb.texture_margin_top = 14
	sb.texture_margin_bottom = 14
	sb.modulate_color = cor
	return sb


static func rotulo(texto: String, tam := 40, cor := FOSFORO, fonte_nome := "crt") -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font", fonte(fonte_nome))
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func moldura_crt() -> StyleBoxFlat:
	## Bisel de plástico do monitor (objeto físico do mundo, não um "cartão").
	var sb := StyleBoxFlat.new()
	sb.bg_color = MOLDURA
	sb.border_color = Color("17150f")
	sb.set_border_width_all(6)
	sb.set_corner_radius_all(34)
	sb.corner_detail = 6
	sb.shadow_size = 0
	return sb


## Etiqueta de fita (só leitura, não é botão): títulos e avisos "colados" na tela.
static func etiqueta(texto: String, tam := 40, incl := -2.0, cor := FITA) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := fita_box(cor)
	sb.content_margin_left = 36
	sb.content_margin_right = 36
	sb.content_margin_top = 10
	sb.content_margin_bottom = 12
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := rotulo(texto, tam, TINTA, "marcador")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.rotation_degrees = incl
	return p


## Visor CRT pequeno (fundo de vidro escuro, texto de fósforo): leituras de estado.
static func visor(texto: String, tam := 40, cor := FOSFORO) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("0d1410")
	sb.border_color = MOLDURA
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 4
	sb.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := rotulo(texto, tam, cor)
	p.add_child(l)
	return p
