class_name Mundo
## Instancia os modelos (.glb das receitas) com os materiais do jogo e lê o rig do Maestro.
## Camadas: 1 = personagens/objetos (luzes de preenchimento só nelas), 2 = cenário (luz já assada).

const SH_CENARIO := preload("res://assets/shaders/cenario.gdshader")
const CAMADA_OBJETO := 1
const CAMADA_CENARIO := 2

static var _rigs := {}


static func modelo(nome: String) -> Node3D:
	var cena := load("res://assets/models/%s.glb" % nome) as PackedScene
	return cena.instantiate() as Node3D


static func malhas(n: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(malhas(c))
	return out


## Cenário com luz assada: shader unshaded-por-emissão. Devolve o nó; materiais em get_meta("mats").
static func cenario(nome: String, energia := 1.0, ganho := 1.3, recebe_luz := 0.45) -> Node3D:
	var n := modelo(nome)
	var mats: Array[ShaderMaterial] = []
	for mi in malhas(n):
		var src := mi.get_active_material(0) as StandardMaterial3D
		var m := ShaderMaterial.new()
		m.shader = SH_CENARIO
		m.set_shader_parameter("atlas", src.albedo_texture)
		if src.emission_enabled and src.emission_texture:
			m.set_shader_parameter("emissao", src.emission_texture)
		m.set_shader_parameter("ganho", ganho)
		m.set_shader_parameter("energia", energia)
		m.set_shader_parameter("recebe_luz", recebe_luz)
		mi.material_override = m
		mi.layers = CAMADA_CENARIO
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mats.append(m)
	n.set_meta("mats", mats)
	return n


static func energia(n: Node3D, valor: float) -> void:
	for m in n.get_meta("mats", []):
		(m as ShaderMaterial).set_shader_parameter("energia", valor)


## Objeto/personagem: atlas com filtro nearest, AO assada na cor de vértice, luz dinâmica simples.
static func objeto(nome: String, brilho := 1.0) -> Node3D:
	var n := modelo(nome)
	var mats: Array[StandardMaterial3D] = []
	for mi in malhas(n):
		var m := (mi.get_active_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.vertex_color_use_as_albedo = (mi.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR) != 0
		m.metallic = 0.0
		m.metallic_texture = null
		m.roughness_texture = null
		m.roughness = 0.82
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		if m.emission_enabled:
			m.emission_energy_multiplier = brilho
		mi.material_override = m
		mi.layers = CAMADA_OBJETO
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mats.append(m)
	n.set_meta("mats", mats)
	return n


static func brilho(n: Node3D, valor: float) -> void:
	for m in n.get_meta("mats", []):
		var sm := m as StandardMaterial3D
		if sm.emission_enabled:
			sm.emission_energy_multiplier = valor


static func luz(pai: Node3D, pos: Vector3, energia_luz: float, alcance: float, cor: Color, so_objetos := true) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_energy = energia_luz
	l.omni_range = alcance
	l.light_color = cor
	l.shadow_enabled = false
	l.light_cull_mask = CAMADA_OBJETO if so_objetos else (CAMADA_OBJETO | CAMADA_CENARIO)
	pai.add_child(l)
	return l


static func rig(id := "maestro") -> Dictionary:
	if not _rigs.has(id):
		_rigs[id] = (load("res://data/rigs/%s.json" % id) as JSON).data
	return _rigs[id]


## Blender (Z para cima, frente -Y) -> Godot (Y para cima, frente +Z).
static func b2g(p) -> Vector3:
	return Vector3(p[0], p[2], -p[1])


static func olhar(de: Vector3, para: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, de).looking_at(para, Vector3.UP)
