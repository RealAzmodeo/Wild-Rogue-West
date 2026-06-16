# shield_visual.gd
extends Node2D

var parent_player = null

func _ready() -> void:
	parent_player = get_parent()

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if parent_player and parent_player.has_method("has_active_effect") and parent_player.has_active_effect("shield"):
		# Dibujar un escudo de energía azul translúcido con un contorno brillante
		draw_circle(Vector2.ZERO, 36.0, Color(0.2, 0.6, 1.0, 0.15))
		draw_arc(Vector2.ZERO, 36.0, 0.0, 2.0 * PI, 64, Color(0.2, 0.7, 1.0, 0.8), 2.5, true)
