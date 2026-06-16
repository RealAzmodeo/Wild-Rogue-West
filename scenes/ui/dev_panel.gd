# dev_panel.gd
extends PanelContainer

signal hand_size_changed(new_size: int)
signal duration_mult_changed(new_mult: float)
signal enemy_hp_mult_changed(new_mult: float)
signal enemy_limit_changed(new_limit: int)
signal player_max_hp_changed(amount: float)
signal invulnerability_toggled(state: bool)
signal add_xp_requested(amount: float)
signal level_up_requested()
signal heal_player_requested()
signal add_gems_requested(amount: int)
signal spawn_portal_requested()

var dev_hand_size: int = 6
var dev_duration_mult: float = 1.0
var dev_enemy_hp_mult: float = 1.0
var max_enemy_limit: int = 40

var lbl_hand: Label
var lbl_dur: Label
var lbl_ehp: Label
var lbl_lim: Label
var lbl_php: Label
var lbl_inv: Label

var dev_toggle_btn: Button
var is_inv: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_toggle_button.call_deferred()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_F1:
		toggle_visibility()

func toggle_visibility() -> void:
	visible = not visible

func _setup_toggle_button() -> void:
	# Encontrar el CanvasLayer HUD de forma robusta
	var hud = get_parent()
	if not hud:
		return
		
	# Crear el botón flotante de toggle
	dev_toggle_btn = Button.new()
	dev_toggle_btn.text = "🔧 DEV"
	dev_toggle_btn.custom_minimum_size = Vector2(65, 30)
	dev_toggle_btn.anchors_preset = 1 # Top Right
	dev_toggle_btn.anchor_left = 1.0
	dev_toggle_btn.anchor_right = 1.0
	dev_toggle_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	dev_toggle_btn.offset_left = -80
	dev_toggle_btn.offset_top = 22
	dev_toggle_btn.process_mode = Node.PROCESS_MODE_ALWAYS
	
	# Estilo del botón (oscuro con borde amarillo)
	var btn_style = StyleBoxFlat.new()
	btn_style.bg_color = Color(0.1, 0.1, 0.12, 0.85)
	btn_style.border_width_left = 1
	btn_style.border_width_top = 1
	btn_style.border_width_right = 1
	btn_style.border_width_bottom = 1
	btn_style.border_color = Color(1.0, 0.85, 0.2)
	btn_style.set_corner_radius_all(4)
	dev_toggle_btn.add_theme_stylebox_override("normal", btn_style)
	dev_toggle_btn.add_theme_stylebox_override("hover", btn_style)
	dev_toggle_btn.add_theme_stylebox_override("pressed", btn_style)
	dev_toggle_btn.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	
	hud.add_child(dev_toggle_btn)
	dev_toggle_btn.pressed.connect(toggle_visibility)

func setup_dev_panel(player_max_hp: float, is_invulnerable: bool) -> void:
	is_inv = is_invulnerable
	visible = false
	custom_minimum_size = Vector2(260, 385)
	anchors_preset = 1 # Top Right
	anchor_left = 1.0
	anchor_right = 1.0
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_left = -280
	offset_top = 60
	
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.06, 0.06, 0.08, 0.95)
	panel_style.border_width_left = 2
	panel_style.border_width_top = 2
	panel_style.border_width_right = 2
	panel_style.border_width_bottom = 2
	panel_style.border_color = Color(1.0, 0.85, 0.2, 0.5)
	panel_style.set_corner_radius_all(10)
	add_theme_stylebox_override("panel", panel_style)
	
	var margin_container = MarginContainer.new()
	margin_container.add_theme_constant_override("margin_left", 12)
	margin_container.add_theme_constant_override("margin_top", 12)
	margin_container.add_theme_constant_override("margin_right", 12)
	margin_container.add_theme_constant_override("margin_bottom", 12)
	add_child(margin_container)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin_container.add_child(vbox)
	
	# Título
	var title = Label.new()
	title.text = "🔧 DEV PANEL"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	title.add_theme_font_size_override("font_size", 14)
	vbox.add_child(title)
	vbox.add_child(HSeparator.new())
	
	# Fila 1: Cartas a robar
	var row_hand = HBoxContainer.new()
	lbl_hand = Label.new()
	lbl_hand.text = "Mano: %d" % dev_hand_size
	lbl_hand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_hand.add_theme_font_size_override("font_size", 11)
	var btn_hand_dec = Button.new()
	btn_hand_dec.text = "-"
	btn_hand_dec.custom_minimum_size = Vector2(25, 25)
	btn_hand_dec.pressed.connect(func(): _adjust_dev_hand_size(-1))
	var btn_hand_inc = Button.new()
	btn_hand_inc.text = "+"
	btn_hand_inc.custom_minimum_size = Vector2(25, 25)
	btn_hand_inc.pressed.connect(func(): _adjust_dev_hand_size(1))
	row_hand.add_child(lbl_hand)
	row_hand.add_child(btn_hand_dec)
	row_hand.add_child(btn_hand_inc)
	vbox.add_child(row_hand)
	
	# Fila 2: Multiplicador de duración de cartas
	var row_dur = HBoxContainer.new()
	lbl_dur = Label.new()
	lbl_dur.text = "Duración: %d%%" % round(dev_duration_mult * 100)
	lbl_dur.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_dur.add_theme_font_size_override("font_size", 11)
	var btn_dur_dec = Button.new()
	btn_dur_dec.text = "-"
	btn_dur_dec.custom_minimum_size = Vector2(25, 25)
	btn_dur_dec.pressed.connect(func(): _adjust_dev_duration(-0.25))
	var btn_dur_inc = Button.new()
	btn_dur_inc.text = "+"
	btn_dur_inc.custom_minimum_size = Vector2(25, 25)
	btn_dur_inc.pressed.connect(func(): _adjust_dev_duration(0.25))
	row_dur.add_child(lbl_dur)
	row_dur.add_child(btn_dur_dec)
	row_dur.add_child(btn_dur_inc)
	vbox.add_child(row_dur)
	
	# Fila 3: Vida de Enemigos
	var row_ehp = HBoxContainer.new()
	lbl_ehp = Label.new()
	lbl_ehp.text = "HP Enemigos: %d%%" % round(dev_enemy_hp_mult * 100)
	lbl_ehp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_ehp.add_theme_font_size_override("font_size", 11)
	var btn_ehp_dec = Button.new()
	btn_ehp_dec.text = "-"
	btn_ehp_dec.custom_minimum_size = Vector2(25, 25)
	btn_ehp_dec.pressed.connect(func(): _adjust_dev_enemy_hp(-0.25))
	var btn_ehp_inc = Button.new()
	btn_ehp_inc.text = "+"
	btn_ehp_inc.custom_minimum_size = Vector2(25, 25)
	btn_ehp_inc.pressed.connect(func(): _adjust_dev_enemy_hp(0.25))
	row_ehp.add_child(lbl_ehp)
	row_ehp.add_child(btn_ehp_dec)
	row_ehp.add_child(btn_ehp_inc)
	vbox.add_child(row_ehp)
	
	# Fila 3.5: Límite de Enemigos
	var row_lim = HBoxContainer.new()
	lbl_lim = Label.new()
	lbl_lim.text = "Lím. Enemigos: %d" % max_enemy_limit
	lbl_lim.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_lim.add_theme_font_size_override("font_size", 11)
	var btn_lim_dec = Button.new()
	btn_lim_dec.text = "-"
	btn_lim_dec.custom_minimum_size = Vector2(25, 25)
	btn_lim_dec.pressed.connect(func(): _adjust_max_enemy_limit(-5))
	var btn_lim_inc = Button.new()
	btn_lim_inc.text = "+"
	btn_lim_inc.custom_minimum_size = Vector2(25, 25)
	btn_lim_inc.pressed.connect(func(): _adjust_max_enemy_limit(5))
	row_lim.add_child(lbl_lim)
	row_lim.add_child(btn_lim_dec)
	row_lim.add_child(btn_lim_inc)
	vbox.add_child(row_lim)
	
	# Fila 4: Vida Máxima del Jugador
	var row_php = HBoxContainer.new()
	lbl_php = Label.new()
	lbl_php.text = "HP Máx Jug: %d" % player_max_hp
	lbl_php.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_php.add_theme_font_size_override("font_size", 11)
	var btn_php_dec = Button.new()
	btn_php_dec.text = "-"
	btn_php_dec.custom_minimum_size = Vector2(25, 25)
	btn_php_dec.pressed.connect(func(): player_max_hp_changed.emit(-5.0))
	var btn_php_inc = Button.new()
	btn_php_inc.text = "+"
	btn_php_inc.custom_minimum_size = Vector2(25, 25)
	btn_php_inc.pressed.connect(func(): player_max_hp_changed.emit(5.0))
	row_php.add_child(lbl_php)
	row_php.add_child(btn_php_dec)
	row_php.add_child(btn_php_inc)
	vbox.add_child(row_php)
	
	# Fila 5: Jugador Invencible
	var row_inv = HBoxContainer.new()
	lbl_inv = Label.new()
	lbl_inv.text = "Invencible: " + ("SÍ" if is_invulnerable else "NO")
	lbl_inv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_inv.add_theme_font_size_override("font_size", 11)
	var btn_inv = Button.new()
	btn_inv.text = "Alternar"
	btn_inv.custom_minimum_size = Vector2(80, 25)
	btn_inv.pressed.connect(func(): 
		is_inv = not is_inv
		lbl_inv.text = "Invencible: " + ("SÍ" if is_inv else "NO")
		invulnerability_toggled.emit(is_inv)
	)
	row_inv.add_child(lbl_inv)
	row_inv.add_child(btn_inv)
	vbox.add_child(row_inv)
	
	vbox.add_child(HSeparator.new())
	
	# Fila 6: Botones de Acción
	var row_actions = HBoxContainer.new()
	row_actions.alignment = BoxContainer.ALIGNMENT_CENTER
	row_actions.add_theme_constant_override("separation", 6)
	
	var btn_xp = Button.new()
	btn_xp.text = "+5 XP"
	btn_xp.custom_minimum_size = Vector2(70, 30)
	btn_xp.add_theme_font_size_override("font_size", 10)
	btn_xp.pressed.connect(func(): add_xp_requested.emit(5.0))
	
	var btn_lvl = Button.new()
	btn_lvl.text = "Nivel Up"
	btn_lvl.custom_minimum_size = Vector2(70, 30)
	btn_lvl.add_theme_font_size_override("font_size", 10)
	btn_lvl.pressed.connect(func(): level_up_requested.emit())
	
	var btn_heal = Button.new()
	btn_heal.text = "Curar"
	btn_heal.custom_minimum_size = Vector2(70, 30)
	btn_heal.add_theme_font_size_override("font_size", 10)
	btn_heal.pressed.connect(func(): heal_player_requested.emit())
	
	row_actions.add_child(btn_xp)
	row_actions.add_child(btn_lvl)
	row_actions.add_child(btn_heal)
	vbox.add_child(row_actions)
	
	# Fila 7: Botón para añadir Fragmentos (Testeo) y Botón de Portal
	var row_actions_2 = HBoxContainer.new()
	row_actions_2.alignment = BoxContainer.ALIGNMENT_CENTER
	row_actions_2.add_theme_constant_override("separation", 6)
	
	var btn_gems = Button.new()
	btn_gems.text = "+20 💎"
	btn_gems.custom_minimum_size = Vector2(100, 30)
	btn_gems.add_theme_font_size_override("font_size", 10)
	btn_gems.pressed.connect(func(): add_gems_requested.emit(20))
	row_actions_2.add_child(btn_gems)
	
	var btn_portal = Button.new()
	btn_portal.text = "Invocar Portal 🌌"
	btn_portal.custom_minimum_size = Vector2(100, 30)
	btn_portal.add_theme_font_size_override("font_size", 10)
	
	var portal_btn_style = StyleBoxFlat.new()
	portal_btn_style.bg_color = Color(0.3, 0.05, 0.35, 0.85)
	portal_btn_style.border_width_left = 1
	portal_btn_style.border_width_top = 1
	portal_btn_style.border_width_right = 1
	portal_btn_style.border_width_bottom = 1
	portal_btn_style.border_color = Color(0.9, 0.2, 0.9)
	portal_btn_style.set_corner_radius_all(4)
	
	btn_portal.add_theme_stylebox_override("normal", portal_btn_style)
	btn_portal.add_theme_stylebox_override("hover", portal_btn_style)
	btn_portal.add_theme_stylebox_override("pressed", portal_btn_style)
	btn_portal.add_theme_color_override("font_color", Color(0.9, 0.2, 0.9))
	btn_portal.pressed.connect(func(): spawn_portal_requested.emit())
	
	row_actions_2.add_child(btn_portal)
	vbox.add_child(row_actions_2)

func _adjust_dev_hand_size(amount: int) -> void:
	dev_hand_size = clamp(dev_hand_size + amount, 1, 10)
	lbl_hand.text = "Mano: %d" % dev_hand_size
	hand_size_changed.emit(dev_hand_size)

func _adjust_dev_duration(amount: float) -> void:
	dev_duration_mult = clamp(dev_duration_mult + amount, 0.25, 4.0)
	lbl_dur.text = "Duración: %d%%" % round(dev_duration_mult * 100)
	duration_mult_changed.emit(dev_duration_mult)

func _adjust_dev_enemy_hp(amount: float) -> void:
	dev_enemy_hp_mult = clamp(dev_enemy_hp_mult + amount, 0.25, 5.0)
	lbl_ehp.text = "HP Enemigos: %d%%" % round(dev_enemy_hp_mult * 100)
	enemy_hp_mult_changed.emit(dev_enemy_hp_mult)

func _adjust_max_enemy_limit(amount: int) -> void:
	max_enemy_limit = clamp(max_enemy_limit + amount, 5, 120)
	lbl_lim.text = "Lím. Enemigos: %d" % max_enemy_limit
	enemy_limit_changed.emit(max_enemy_limit)

func update_player_hp_label(new_max_hp: float) -> void:
	if lbl_php:
		lbl_php.text = "HP Máx Jug: %d" % new_max_hp
