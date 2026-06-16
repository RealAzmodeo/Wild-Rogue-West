# card_ui.gd
extends PanelContainer

signal card_clicked()

@onready var element_label: Label = $VBoxContainer/ElementLabel
@onready var name_label: Label = $VBoxContainer/NameLabel
@onready var damage_label: Label = $VBoxContainer/DamageLabel
@onready var duration_bar: ProgressBar = $VBoxContainer/DurationBar

var original_style: StyleBoxFlat
var active_style: StyleBoxFlat
var target_modulate: Color = Color.WHITE

func _ready() -> void:
	# Obtener los estilos de fondo definidos en la escena
	original_style = get_theme_stylebox("panel").duplicate()
	active_style = original_style.duplicate()
	
	# El estilo activo tendrá un borde dorado brillante muy premium
	active_style.border_width_left = 2
	active_style.border_width_top = 2
	active_style.border_width_right = 2
	active_style.border_width_bottom = 2
	active_style.border_color = Color(1.0, 0.85, 0.2, 1.0) # Dorado
	
	# Hacer que el control detecte mouse
	mouse_filter = Control.MOUSE_FILTER_STOP
	pivot_offset = custom_minimum_size / 2
	
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)

func set_card_data(card: Card, is_active: bool) -> void:
	if not card:
		return
		
	# 1. Configurar textos e iconos
	var emoji = "🔥"
	if card.element == "Hielo":
		emoji = "❄️"
	elif card.element == "Rayo":
		emoji = "⚡"
	elif card.element == "Normal":
		emoji = "🎯"
	elif card.element == "Área":
		emoji = "💥"
	elif card.element == "Especial":
		if card.continuous_type == "magnet":
			emoji = "🧲"
		elif card.continuous_type == "shield":
			emoji = "🛡️"
		elif card.continuous_type == "energy_balls":
			emoji = "🔮"
		else:
			emoji = "✨"
		
	element_label.text = emoji + " " + card.element.to_upper()
	name_label.text = card.card_name
	
	# Mostrar DMG solo si hace daño
	if card.damage > 0.0:
		damage_label.text = "DMG: " + str(card.damage)
		damage_label.visible = true
	else:
		damage_label.visible = false
	
	# 2. Configurar colores de los elementos
	var card_color = card.projectile_color
	var bg_tint = Color(card_color.r * 0.18, card_color.g * 0.18, card_color.b * 0.18, 0.9)
	
	original_style.bg_color = bg_tint
	active_style.bg_color = bg_tint
	
	# 3. Aplicar estado Activo / Inactivo
	if is_active:
		add_theme_stylebox_override("panel", active_style)
		duration_bar.visible = true
		
		var bar_fill: StyleBoxFlat = duration_bar.get_theme_stylebox("fill")
		if bar_fill:
			var unique_fill = bar_fill.duplicate()
			unique_fill.bg_color = card.projectile_color
			duration_bar.add_theme_stylebox_override("fill", unique_fill)
			
		position.y = -12
		target_modulate = Color(1.0, 1.0, 1.0, 1.0)
	else:
		add_theme_stylebox_override("panel", original_style)
		duration_bar.visible = false
		position.y = 0
		target_modulate = Color(0.65, 0.65, 0.65, 0.8)
		
	modulate = target_modulate

func update_duration(time_left: float, max_duration: float) -> void:
	if duration_bar.visible:
		duration_bar.max_value = max_duration
		duration_bar.value = time_left

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		card_clicked.emit()
		accept_event()

func _on_mouse_entered() -> void:
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(1.06, 1.06), 0.1)
	modulate = Color(1.1, 1.1, 1.1, 1.0)

func _on_mouse_exited() -> void:
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.1)
	modulate = target_modulate
