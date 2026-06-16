# portal.gd
extends Node2D

signal player_entered(portal_node)

@export var is_active: bool = true:
	set(value):
		is_active = value
		if is_node_ready():
			_update_portal_state()

func _ready() -> void:
	add_to_group("portals")
	$Area2D.body_entered.connect(_on_body_entered)
	_update_portal_state()

func _process(delta: float) -> void:
	# Rotación misteriosa del portal
	if is_active:
		$Sprite2D.rotation += 1.8 * delta
	else:
		$Sprite2D.rotation += 0.3 * delta

func _on_body_entered(body: Node2D) -> void:
	if is_active and body.is_in_group("player"):
		player_entered.emit(self)

func _update_portal_state() -> void:
	if is_active:
		$Sprite2D.modulate = Color(0.8, 0.2, 1.0) # Púrpura brillante
		$Label.text = "PORTAL AL VACÍO 🌌"
		$Label.add_theme_color_override("font_color", Color(0.8, 0.2, 1.0))
	else:
		$Sprite2D.modulate = Color(0.3, 0.3, 0.35) # Gris apagado
		$Label.text = "❌ PORTAL CLAUSURADO"
		$Label.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
