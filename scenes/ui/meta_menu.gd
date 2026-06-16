# meta_menu.gd
extends Panel

signal upgrade_purchased(node_id: String)
signal play_pressed()

var node_labels: Dictionary = {}
var meta_fragments_label: Label = null
var meta_detail_title: Label = null
var meta_detail_desc: Label = null
var meta_detail_status: Label = null

var node_configs: Dictionary = {}
var unlocked_nodes: Array = []
var total_fragments: int = 0

var tree_panel: Control = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func setup_menu(configs: Dictionary, initial_unlocked: Array, initial_fragments: int) -> void:
	node_configs = configs
	unlocked_nodes = initial_unlocked
	total_fragments = initial_fragments
	
	visible = false
	anchors_preset = 15 # Fullscreen
	anchor_left = 0.0
	anchor_top = 0.0
	anchor_right = 1.0
	anchor_bottom = 1.0
	
	var bg_style = StyleBoxFlat.new()
	bg_style.bg_color = Color(0.04, 0.04, 0.06, 0.98) # Fondo oscuro
	bg_style.border_width_left = 4
	bg_style.border_width_top = 4
	bg_style.border_width_right = 4
	bg_style.border_width_bottom = 4
	bg_style.border_color = Color(0.15, 0.25, 0.4, 0.6)
	add_theme_stylebox_override("panel", bg_style)
	
	# Control para contener y pintar el árbol
	tree_panel = Control.new()
	tree_panel.name = "TreePanel"
	tree_panel.anchors_preset = 15
	tree_panel.anchor_left = 0.0
	tree_panel.anchor_top = 0.0
	tree_panel.anchor_right = 1.0
	tree_panel.anchor_bottom = 1.0
	add_child(tree_panel)
	tree_panel.draw.connect(_draw_tree_lines)
	
	# Cabecera (Header)
	var header = HBoxContainer.new()
	header.name = "Header"
	header.anchors_preset = 10 # Top Wide
	header.anchor_left = 0.0
	header.anchor_top = 0.0
	header.anchor_right = 1.0
	header.anchor_bottom = 0.0
	header.offset_left = 40
	header.offset_top = 30
	header.offset_right = -40
	header.offset_bottom = 80
	
	var menu_title = Label.new()
	menu_title.text = "🌌 ARBOL DE META-PROGRESION"
	menu_title.add_theme_font_size_override("font_size", 20)
	menu_title.add_theme_color_override("font_color", Color(0.2, 0.8, 1.0)) # Cian
	menu_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(menu_title)
	
	meta_fragments_label = Label.new()
	meta_fragments_label.name = "FragmentsLabel"
	meta_fragments_label.text = "💎 " + str(total_fragments)
	meta_fragments_label.add_theme_font_size_override("font_size", 20)
	meta_fragments_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2)) # Dorado
	header.add_child(meta_fragments_label)
	add_child(header)
	
	# Crear botones del árbol y etiquetas de información
	for node_id in node_configs.keys():
		var config = node_configs[node_id]
		var btn = Button.new()
		btn.name = node_id
		btn.custom_minimum_size = Vector2(70, 70)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.icon = config.icon
		btn.expand_icon = true
		
		# Posicionar centrado
		btn.position = config.pos - Vector2(35, 35)
		
		# Conectar eventos
		btn.pressed.connect(func(): upgrade_purchased.emit(node_id))
		btn.mouse_entered.connect(func(): _show_node_details(node_id))
		
		tree_panel.add_child(btn)
		
		# Crear etiqueta de información directamente debajo del botón
		var lbl = Label.new()
		lbl.name = node_id + "_Label"
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
		lbl.add_theme_font_size_override("font_size", 9)
		
		# Posicionarlo justo debajo del botón
		lbl.custom_minimum_size = Vector2(120, 35)
		lbl.position = config.pos + Vector2(-60, 42)
		
		tree_panel.add_child(lbl)
		node_labels[node_id] = lbl
		
	# Panel de detalles inferior
	var detail_panel = PanelContainer.new()
	detail_panel.name = "DetailPanel"
	detail_panel.custom_minimum_size = Vector2(700, 110)
	detail_panel.anchors_preset = 7 # Bottom Center
	detail_panel.anchor_left = 0.5
	detail_panel.anchor_top = 1.0
	detail_panel.anchor_right = 0.5
	detail_panel.anchor_bottom = 1.0
	detail_panel.grow_horizontal = 2
	detail_panel.grow_vertical = 0
	detail_panel.offset_left = -350
	detail_panel.offset_top = -140
	detail_panel.offset_right = 350
	detail_panel.offset_bottom = -30
	
	var detail_style = StyleBoxFlat.new()
	detail_style.bg_color = Color(0.08, 0.09, 0.12, 0.95)
	detail_style.border_width_left = 2
	detail_style.border_width_top = 2
	detail_style.border_width_right = 2
	detail_style.border_width_bottom = 2
	detail_style.border_color = Color(0.2, 0.4, 0.7, 0.8)
	detail_style.set_corner_radius_all(8)
	detail_panel.add_theme_stylebox_override("panel", detail_style)
	add_child(detail_panel)
	
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 15)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 15)
	margin.add_theme_constant_override("margin_bottom", 10)
	detail_panel.add_child(margin)
	
	var detail_vbox = VBoxContainer.new()
	margin.add_child(detail_vbox)
	
	meta_detail_title = Label.new()
	meta_detail_title.name = "Title"
	meta_detail_title.text = "Selecciona una mejora para ver detalles"
	meta_detail_title.add_theme_font_size_override("font_size", 14)
	meta_detail_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	detail_vbox.add_child(meta_detail_title)
	
	meta_detail_desc = Label.new()
	meta_detail_desc.name = "Description"
	meta_detail_desc.text = "Haz clic en una mejora disponible para desbloquearla usando tus fragmentos de alma."
	meta_detail_desc.add_theme_font_size_override("font_size", 11)
	meta_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	detail_vbox.add_child(meta_detail_desc)
	
	meta_detail_status = Label.new()
	meta_detail_status.name = "Status"
	meta_detail_status.text = ""
	meta_detail_status.add_theme_font_size_override("font_size", 11)
	detail_vbox.add_child(meta_detail_status)
	
	# Botón de Jugar en el menú
	var play_btn = Button.new()
	play_btn.name = "PlayButton"
	play_btn.text = "INICIAR PARTIDA ⚔️"
	play_btn.custom_minimum_size = Vector2(200, 50)
	play_btn.anchors_preset = 3 # Bottom Right
	play_btn.anchor_left = 1.0
	play_btn.anchor_top = 1.0
	play_btn.anchor_right = 1.0
	play_btn.anchor_bottom = 1.0
	play_btn.grow_horizontal = 0
	play_btn.grow_vertical = 0
	play_btn.offset_left = -230
	play_btn.offset_top = -100
	play_btn.offset_right = -30
	play_btn.offset_bottom = -50
	
	var play_style = StyleBoxFlat.new()
	play_style.bg_color = Color(0.1, 0.45, 0.2, 0.95)
	play_style.border_width_left = 2
	play_style.border_width_top = 2
	play_style.border_width_right = 2
	play_style.border_width_bottom = 2
	play_style.border_color = Color(0.2, 0.8, 0.4)
	play_style.set_corner_radius_all(6)
	play_btn.add_theme_stylebox_override("normal", play_style)
	
	var play_hover_style = play_style.duplicate()
	play_hover_style.bg_color = Color(0.15, 0.55, 0.25, 0.95)
	play_hover_style.border_color = Color(0.3, 0.9, 0.5)
	play_btn.add_theme_stylebox_override("hover", play_hover_style)
	
	add_child(play_btn)
	play_btn.pressed.connect(func(): play_pressed.emit())
	
	# Inicializar estados de los botones
	update_state(unlocked_nodes, total_fragments)

func update_state(current_unlocked: Array, current_fragments: int) -> void:
	unlocked_nodes = current_unlocked
	total_fragments = current_fragments
	
	if not tree_panel:
		return
		
	# Actualizar contador de fragmentos en el header
	if meta_fragments_label:
		meta_fragments_label.text = "💎 " + str(total_fragments)
		
	for node_id in node_configs.keys():
		var config = node_configs[node_id]
		var btn = tree_panel.get_node_or_null(node_id)
		
		var is_unlocked = node_id in unlocked_nodes
		var is_buyable = true
		for prereq in config.prereqs:
			if not prereq in unlocked_nodes:
				is_buyable = false
				break
				
		if btn:
			btn.text = "" # Solo usamos el icono
			
			var btn_style = StyleBoxFlat.new()
			btn_style.set_corner_radius_all(8)
			btn_style.border_width_left = 2
			btn_style.border_width_top = 2
			btn_style.border_width_right = 2
			btn_style.border_width_bottom = 2
			
			if is_unlocked:
				btn_style.bg_color = Color(0.25, 0.2, 0.05, 0.9)
				btn_style.border_color = Color(1.0, 0.85, 0.2, 1.0)
				btn.modulate = Color.WHITE
			elif is_buyable:
				btn_style.bg_color = Color(0.12, 0.12, 0.15, 0.9)
				btn_style.border_color = Color(0.9, 0.9, 0.9, 1.0)
				btn.modulate = Color.WHITE
			else:
				btn_style.bg_color = Color(0.06, 0.06, 0.08, 0.4)
				btn_style.border_color = Color(0.2, 0.2, 0.25, 0.4)
				btn.modulate = Color(0.5, 0.5, 0.5, 0.6) # Opaco si bloqueado
				
			btn.add_theme_stylebox_override("normal", btn_style)
			
			var hover_style = btn_style.duplicate()
			if is_unlocked:
				hover_style.bg_color = Color(0.35, 0.28, 0.07, 0.95)
			elif is_buyable:
				hover_style.bg_color = Color(0.22, 0.22, 0.28, 0.95)
			else:
				hover_style.bg_color = Color(0.06, 0.06, 0.08, 0.4)
			btn.add_theme_stylebox_override("hover", hover_style)
			btn.add_theme_stylebox_override("pressed", btn_style)
			
		# Actualizar etiqueta inferior
		var lbl = node_labels.get(node_id)
		if lbl:
			if is_unlocked:
				lbl.text = config.name + "\n✔️"
				lbl.add_theme_color_override("font_color", Color(0.2, 0.8, 0.4))
			elif is_buyable:
				lbl.text = config.name + "\n" + str(config.cost) + " 💎"
				lbl.add_theme_color_override("font_color", Color.WHITE)
			else:
				lbl.text = config.name + "\n" + str(config.cost) + " 💎"
				lbl.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
				
	# Redibujar líneas
	tree_panel.queue_redraw()

func _draw_tree_lines() -> void:
	if not tree_panel:
		return
		
	# Dibujar cada conexión
	for node_id in node_configs.keys():
		var config = node_configs[node_id]
		for prereq_id in config.prereqs:
			if node_configs.has(prereq_id):
				var p1 = config.pos
				var p2 = node_configs[prereq_id].pos
				
				var color = Color(0.25, 0.25, 0.3, 0.8) # Bloqueado
				
				var target_unlocked = node_id in unlocked_nodes
				var prereq_unlocked = prereq_id in unlocked_nodes
				
				if target_unlocked and prereq_unlocked:
					color = Color(1.0, 0.85, 0.2, 1.0) # Dorado
				elif prereq_unlocked:
					color = Color(1.0, 1.0, 1.0, 0.9) # Blanco
					
				tree_panel.draw_line(p1, p2, color, 4.0, true)

func _show_node_details(node_id: String, override_status: String = "") -> void:
	if not meta_detail_title or not meta_detail_desc or not meta_detail_status:
		return
		
	var config = node_configs[node_id]
	meta_detail_title.text = "🌟 " + config.name.to_upper()
	meta_detail_desc.text = config.desc
	
	if override_status != "":
		meta_detail_status.text = override_status
		meta_detail_status.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
	else:
		if node_id in unlocked_nodes:
			meta_detail_status.text = "ADQUIRIDO ✔️"
			meta_detail_status.add_theme_color_override("font_color", Color(0.2, 0.8, 0.4))
		else:
			var prereqs_met = true
			for prereq in config.prereqs:
				if not prereq in unlocked_nodes:
					prereqs_met = false
					break
			if prereqs_met:
				meta_detail_status.text = "COMPRAR POR: %d 💎 (Disponible)" % config.cost
				meta_detail_status.add_theme_color_override("font_color", Color.WHITE)
			else:
				meta_detail_status.text = "BLOQUEADO (Requiere nodo anterior)"
				meta_detail_status.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))

func show_purchase_error(node_id: String, msg: String) -> void:
	_show_node_details(node_id, msg)
