# start_menu.gd
extends Panel

signal play_pressed()
signal upgrades_pressed()
signal exit_pressed()

var total_fragments_label: Label = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func setup_menu(initial_fragments: int) -> void:
	visible = false
	anchors_preset = 15 # Fullscreen
	anchor_left = 0.0
	anchor_top = 0.0
	anchor_right = 1.0
	anchor_bottom = 1.0
	
	# Estilo de fondo: Marrón oscuro profundo con un borde dorado suave
	var bg_style = StyleBoxFlat.new()
	bg_style.bg_color = Color(0.08, 0.06, 0.05, 0.99)
	bg_style.border_width_left = 4
	bg_style.border_width_top = 4
	bg_style.border_width_right = 4
	bg_style.border_width_bottom = 4
	bg_style.border_color = Color(0.65, 0.45, 0.15, 0.5)
	add_theme_stylebox_override("panel", bg_style)
	
	var vbox = VBoxContainer.new()
	vbox.name = "VBox"
	vbox.anchors_preset = 8 # Center
	vbox.anchor_left = 0.5
	vbox.anchor_top = 0.5
	vbox.anchor_right = 0.5
	vbox.anchor_bottom = 0.5
	vbox.grow_horizontal = Control.GROW_DIRECTION_BOTH
	vbox.grow_vertical = Control.GROW_DIRECTION_BOTH
	vbox.offset_left = -250
	vbox.offset_top = -220
	vbox.offset_right = 250
	vbox.offset_bottom = 220
	vbox.add_theme_constant_override("separation", 20)
	add_child(vbox)
	
	# Título Principal (Estilo Oeste / Retro)
	var title = Label.new()
	title.text = "🌵 WILD ROGUE WEST 🌵"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(1.0, 0.7, 0.2)) # Naranja/Dorado
	title.add_theme_color_override("font_shadow_color", Color(0.2, 0.1, 0.05))
	title.add_theme_constant_override("shadow_offset_x", 3)
	title.add_theme_constant_override("shadow_offset_y", 3)
	vbox.add_child(title)
	
	# Subtítulo decorativo
	var subtitle = Label.new()
	subtitle.text = "Sobrevive a las hordas del salvaje desierto"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", Color(0.7, 0.6, 0.5))
	vbox.add_child(subtitle)
	
	vbox.add_child(HSeparator.new())
	
	# Indicador de fragmentos
	total_fragments_label = Label.new()
	total_fragments_label.name = "FragmentsLabel"
	total_fragments_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	total_fragments_label.add_theme_font_size_override("font_size", 14)
	total_fragments_label.add_theme_color_override("font_color", Color(0.2, 0.8, 1.0)) # Cian brillante
	vbox.add_child(total_fragments_label)
	
	update_fragments(initial_fragments)
	
	vbox.add_child(HSeparator.new())
	
	# Estilos de botones premium
	var btn_normal = StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.18, 0.14, 0.1, 0.9)
	btn_normal.border_width_left = 2
	btn_normal.border_width_top = 2
	btn_normal.border_width_right = 2
	btn_normal.border_width_bottom = 2
	btn_normal.border_color = Color(0.5, 0.35, 0.15, 0.8)
	btn_normal.set_corner_radius_all(6)
	
	var btn_hover = btn_normal.duplicate()
	btn_hover.bg_color = Color(0.25, 0.2, 0.15, 0.95)
	btn_hover.border_color = Color(1.0, 0.75, 0.2, 1.0) # Borde dorado brillante
	
	# Botón: Jugar
	var btn_play = Button.new()
	btn_play.text = "JUGAR PARTIDA ⚔️"
	btn_play.custom_minimum_size = Vector2(250, 45)
	btn_play.add_theme_font_size_override("font_size", 13)
	btn_play.add_theme_stylebox_override("normal", btn_normal)
	btn_play.add_theme_stylebox_override("hover", btn_hover)
	btn_play.add_theme_stylebox_override("pressed", btn_normal)
	btn_play.pressed.connect(func(): play_pressed.emit())
	vbox.add_child(btn_play)
	
	# Botón: Meta-Progreso (Mejoras)
	var btn_upgrades = Button.new()
	btn_upgrades.text = "ARBOL DE MEJORAS 🌌"
	btn_upgrades.custom_minimum_size = Vector2(250, 45)
	btn_upgrades.add_theme_font_size_override("font_size", 13)
	btn_upgrades.add_theme_stylebox_override("normal", btn_normal)
	btn_upgrades.add_theme_stylebox_override("hover", btn_hover)
	btn_upgrades.add_theme_stylebox_override("pressed", btn_normal)
	btn_upgrades.pressed.connect(func(): upgrades_pressed.emit())
	vbox.add_child(btn_upgrades)
	
	# Botón: Salir
	var btn_exit = Button.new()
	btn_exit.text = "SALIR DEL JUEGO 🚪"
	btn_exit.custom_minimum_size = Vector2(250, 45)
	btn_exit.add_theme_font_size_override("font_size", 13)
	
	var exit_normal = btn_normal.duplicate()
	exit_normal.bg_color = Color(0.15, 0.08, 0.08, 0.9)
	exit_normal.border_color = Color(0.5, 0.2, 0.2, 0.8)
	var exit_hover = btn_hover.duplicate()
	exit_hover.bg_color = Color(0.22, 0.1, 0.1, 0.95)
	exit_hover.border_color = Color(0.9, 0.3, 0.3, 1.0)
	
	btn_exit.add_theme_stylebox_override("normal", exit_normal)
	btn_exit.add_theme_stylebox_override("hover", exit_hover)
	btn_exit.add_theme_stylebox_override("pressed", exit_normal)
	btn_exit.pressed.connect(func(): exit_pressed.emit())
	vbox.add_child(btn_exit)

func update_fragments(fragments: int) -> void:
	if total_fragments_label:
		total_fragments_label.text = "💎 Fragmentos de Alma Acumulados: %d" % fragments
