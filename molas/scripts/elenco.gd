class_name Elenco
## Tabela única do elenco: quem é montado em cada dia, peças, travas, modelos novo/desgastado, lugares no palco/salão.
## Pontos do corpo de cada um: res://data/rigs/<id>.json (o mesmo arquivo que as receitas do Blender usam).

const POR_DIA := ["maestro", "tamborim", "cabrita", "dentuco", "cao"]
const ANIMATRONICOS := ["maestro", "tamborim", "cabrita", "dentuco"]

const DADOS := {
	"maestro": {"nome": "MAESTRO", "endo": "ENDOESQUELETO", "pele": "PELE", "travas": ["PESCOÇO", "OMBRO ESQ.", "OMBRO DIR."],
		"palco": [0.0, 3.6, 0.6], "salao": [1.9, -1.4, 0.0], "giro_salao": 15.0, "lado": -1, "deslocamento": 0.0},
	"tamborim": {"nome": "TAMBORIM", "endo": "ENDOESQUELETO", "pele": "PELE", "travas": ["PESCOÇO", "OMBRO ESQ.", "OMBRO DIR."],
		"palco": [-2.3, 3.8, 0.6], "salao": [-1.9, -0.5, 0.0], "giro_salao": -20.0, "lado": 1, "deslocamento": 0.38},
	"cabrita": {"nome": "DONA CABRITA", "endo": "ENDOESQUELETO", "pele": "PELE", "travas": ["PESCOÇO", "OMBRO ESQ.", "OMBRO DIR."],
		"palco": [2.9, 3.8, 0.6], "salao": [0.5, -2.9, 0.0], "giro_salao": 5.0, "lado": 0, "deslocamento": -0.38},
	"dentuco": {"nome": "DENTUÇO", "endo": "ENDOESQUELETO", "pele": "PELE", "travas": ["PESCOÇO", "OMBRO ESQ.", "OMBRO DIR.", "PEITO"],
		"palco": [4.0, 3.1, 0.6], "salao": [3.4, 0.3, 0.0], "giro_salao": -30.0, "lado": -1, "deslocamento": 0.0},
	"cao": {"nome": "CÃO DE COBRE", "endo": "ARMAÇÃO", "pele": "PELE DE COBRE",
		"travas": ["PESCOÇO ESQ.", "PESCOÇO DIR.", "OMBRO ESQ.", "OMBRO DIR.", "PEITO"],
		"palco": [0.0, 0.0, 0.0], "salao": [0.0, 0.0, 0.0], "giro_salao": 0.0, "lado": -1, "deslocamento": 0.0},
}


static func do_dia(dia: int) -> String:
	return POR_DIA[clampi(dia, 1, POR_DIA.size()) - 1]


static func nome(id: String) -> String:
	return DADOS[id]["nome"]


static func modelo(id: String, gasto := false) -> String:
	return "chr_%s%s" % [id, "_desgastado" if gasto else ""]


static func mandibula(id: String, gasto := false) -> String:
	if id == "maestro":
		return "sm_maestro_bico_desgastado" if gasto else "sm_maestro_bico"
	return "sm_%s_mandibula%s" % [id, "_desgastada" if gasto else ""]
