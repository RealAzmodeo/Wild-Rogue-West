# energy_balls_visual.gd
extends Node2D

@export var damage: float = 3.0 # Daño por segundo
@export var orbit_speed: float = 4.0 # Velocidad en radianes
@export var orbit_radius: float = 65.0
@export var ball_count: int = 3

var parent_player = null
var current_angle: float = 0.0

func _ready() -> void:
	parent_player = get_parent()

func _physics_process(delta: float) -> void:
	if not parent_player:
		return
		
	var active = parent_player.has_method("has_active_effect") and parent_player.has_active_effect("energy_balls")
	visible = active
	
	if not active:
		return
		
	current_angle += orbit_speed * delta
	if current_angle >= 2.0 * PI:
		current_angle -= 2.0 * PI
		
	queue_redraw()
	_check_collisions(delta)

func _draw() -> void:
	for i in range(ball_count):
		var angle = current_angle + (i * 2.0 * PI / ball_count)
		var pos = Vector2.RIGHT.rotated(angle) * orbit_radius
		# Efecto de bola con núcleo brillante
		draw_circle(pos, 8.0, Color(0.9, 0.8, 0.1, 0.75)) # Corona de energía
		draw_circle(pos, 5.0, Color(1.0, 1.0, 1.0, 0.95)) # Núcleo blanco

func _check_collisions(delta: float) -> void:
	var enemies = get_tree().get_nodes_in_group("enemies")
	if enemies.is_empty():
		return
		
	for i in range(ball_count):
		var angle = current_angle + (i * 2.0 * PI / ball_count)
		var local_pos = Vector2.RIGHT.rotated(angle) * orbit_radius
		var global_ball_pos = global_position + local_pos
		
		for enemy in enemies:
			if is_instance_valid(enemy) and enemy is CharacterBody2D:
				var dist = global_ball_pos.distance_to(enemy.global_position)
				# Radio de colisión ampliado para facilidad de contacto
				if dist < 32.0:
					var enemy_health = enemy.get_node_or_null("HealthComponent")
					if enemy_health and enemy_health.has_method("take_damage"):
						# Daño continuo aplicado suavemente por frame
						enemy_health.take_damage(damage * delta)
