# game_over_hud.gd
extends PanelContainer

signal upgrades_pressed()
signal retry_pressed()

var game_over_stats_label: Label = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func setup_hud() -> void:
	visible = false
	custom_minimum_size = Vector2(400, 300)
	
	# Centrar en pantalla (1280x720)
	anchors_preset = 8
	anchor_left = 0.5
	anchor_top = 0.5
	anchor_right = 0.5
	anchor_bottom = 0.5
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	offset_left = -200
	offset_top = -150
	offset_right = 200
	offset_bottom = 150
	
	var go_style = StyleBoxFlat.new()
	go_style.bg_color = Color(0.08, 0.03, 0.03, 0.98) # Fondo rojo muy oscuro
	go_style.border_width_left = 3
	go_style.border_width_top = 3
	go_style.border_width_right = 3
	go_style.border_width_bottom = 3
	go_style.border_color = Color(0.8, 0.1, 0.1, 0.8) # Borde rojo
	go_style.set_corner_radius_all(10)
	add_theme_stylebox_override("panel", go_style)
	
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
	title.text = "💀 PARTIDA FINALIZADA 💀"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.9, 0.1, 0.1))
	vbox.add_child(title)
	
	vbox.add_child(HSeparator.new())
	
	game_over_stats_label = Label.new()
	game_over_stats_label.name = "StatsLabel"
	game_over_stats_label.text = "Nivel alcanzado: 1\nFragmentos obtenidos: 0 💎\n\nTotal de fragmentos: 0 💎"
	game_over_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_over_stats_label.add_theme_font_size_override("font_size", 12)
	vbox.add_child(game_over_stats_label)
	
	vbox.add_child(HSeparator.new())
	
	var row_btns = HBoxContainer.new()
	row_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	row_btns.add_theme_constant_override("separation", 20)
	vbox.add_child(row_btns)
	
	var btn_upgrades = Button.new()
	btn_upgrades.text = "🌟 MEJORAS"
	btn_upgrades.custom_minimum_size = Vector2(140, 40)
	btn_upgrades.add_theme_font_size_override("font_size", 11)
	btn_upgrades.pressed.connect(func(): upgrades_pressed.emit())
	row_btns.add_child(btn_upgrades)
	
	var btn_retry = Button.new()
	btn_retry.text = "🔄 REJUGAR"
	btn_retry.custom_minimum_size = Vector2(140, 40)
	btn_retry.add_theme_font_size_override("font_size", 11)
	btn_retry.pressed.connect(func(): retry_pressed.emit())
	row_btns.add_child(btn_retry)

func show_screen(level: int, run_fragments: int, total_fragments: int) -> void:
	if game_over_stats_label:
		game_over_stats_label.text = "Nivel alcanzado: %d\n" % level
		game_over_stats_label.text += "Fragmentos obtenidos: +%d 💎\n\n" % run_fragments
		game_over_stats_label.text += "Total de fragmentos: %d 💎" % total_fragments
	visible = true
