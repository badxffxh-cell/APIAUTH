class_name AreaSegura
extends Control
## Ocupa só a área segura (notch / Dynamic Island nas laterais em paisagem) e escala o conteúdo para manter
## o tamanho físico (64 pt nos alvos de toque) em qualquer orientação. Filhos se posicionam em "unidades de paisagem".

@export var margem := 14.0
var k := 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	get_viewport().size_changed.connect(aplicar)
	aplicar()


func aplicar() -> void:
	var s := Jogo.area_segura(get_viewport())
	k = Jogo.escala_ui(get_viewport())
	position = s.position + Vector2(margem, margem)
	scale = Vector2(k, k)
	size = (s.size - Vector2(margem, margem) * 2.0) / k
