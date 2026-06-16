# pause_menu.gd
extends PanelContainer

signal resume_pressed()
signal menu_pressed()
signal exit_pressed()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func setup_menu() -> void:
	visible = false
	custom_minimum_size = Vector2(320, 260)
	
	# Centrar en pantalla
	anchors_preset = 8
	anchor_left = 0.5
	anchor_top = 0.5
	anchor_right = 0.5
	anchor_bottom = 0.5
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	offset_left = -160
	offset_top = -130
	offset_right = 160
	offset_bottom = 130
	
	# Estilo del panel de pausa
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.06, 0.06, 0.08, 0.96) # Fondo oscuro translúcido
	panel_style.border_width_left = 3
	panel_style.border_width_top = 3
	panel_style.border_width_right = 3
	panel_style.border_width_bottom = 3
	panel_style.border_color = Color(0.5, 0.5, 0.55, 0.5) # Borde gris metálico
	panel_style.set_corner_radius_all(12)
	add_theme_stylebox_override("panel", panel_style)
	
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)
	
	var vbox = VBoxContainer.new()
	vbox.name = "VBox"
	vbox.add_theme_constant_override("separation", 15)
	margin.add_child(vbox)
	
	var title = Label.new()
	title.text = "⏸️ JUEGO EN PAUSA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9))
	vbox.add_child(title)
	
	vbox.add_child(HSeparator.new())
	
	# Estilo para botones de pausa
	var btn_normal = StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.12, 0.12, 0.15, 0.9)
	btn_normal.border_width_left = 1
	btn_normal.border_width_top = 1
	btn_normal.border_width_right = 1
	btn_normal.border_width_bottom = 1
	btn_normal.border_color = Color(0.3, 0.3, 0.35, 0.8)
	btn_normal.set_corner_radius_all(6)
	
	var btn_hover = btn_normal.duplicate()
	btn_hover.bg_color = Color(0.18, 0.18, 0.22, 0.95)
	btn_hover.border_color = Color(0.85, 0.85, 0.9, 1.0)
	
	# Botón: Continuar
	var btn_resume = Button.new()
	btn_resume.text = "CONTINUAR ▶️"
	btn_resume.custom_minimum_size = Vector2(0, 38)
	btn_resume.add_theme_font_size_override("font_size", 11)
	btn_resume.add_theme_stylebox_override("normal", btn_normal)
	btn_resume.add_theme_stylebox_override("hover", btn_hover)
	btn_resume.add_theme_stylebox_override("pressed", btn_normal)
	btn_resume.pressed.connect(func(): resume_pressed.emit())
	vbox.add_child(btn_resume)
	
	# Botón: Volver al menú
	var btn_menu = Button.new()
	btn_menu.text = "MENU PRINCIPAL 🏠"
	btn_menu.custom_minimum_size = Vector2(0, 38)
	btn_menu.add_theme_font_size_override("font_size", 11)
	btn_menu.add_theme_stylebox_override("normal", btn_normal)
	btn_menu.add_theme_stylebox_override("hover", btn_hover)
	btn_menu.add_theme_stylebox_override("pressed", btn_normal)
	btn_menu.pressed.connect(func(): menu_pressed.emit())
	vbox.add_child(btn_menu)
	
	# Botón: Salir del juego
	var btn_exit = Button.new()
	btn_exit.text = "SALIR DEL JUEGO 🚪"
	btn_exit.custom_minimum_size = Vector2(0, 38)
	btn_exit.add_theme_font_size_override("font_size", 11)
	
	var exit_normal = btn_normal.duplicate()
	exit_normal.bg_color = Color(0.16, 0.08, 0.08, 0.9)
	exit_normal.border_color = Color(0.5, 0.2, 0.2, 0.8)
	var exit_hover = btn_hover.duplicate()
	exit_hover.bg_color = Color(0.22, 0.1, 0.1, 0.95)
	exit_hover.border_color = Color(0.9, 0.3, 0.3, 1.0)
	
	btn_exit.add_theme_stylebox_override("normal", exit_normal)
	btn_exit.add_theme_stylebox_override("hover", exit_hover)
	btn_exit.add_theme_stylebox_override("pressed", exit_normal)
	btn_exit.pressed.connect(func(): exit_pressed.emit())
	vbox.add_child(btn_exit)
