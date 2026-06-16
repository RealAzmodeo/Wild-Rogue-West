# projectile.gd
extends Area2D

@export var speed: float = 400.0
@export var damage: float = 2.0
@export var lifetime: float = 3.0
@export var is_area_damage: bool = false
@export var explosion_radius: float = 80.0

# Pre-cargar la escena de partículas de impacto para el hit VFX
var hit_particles_scene = preload("res://scenes/vfx/hit_particles.tscn")

var direction: Vector2 = Vector2.RIGHT
var element: String = "Normal"

func _ready() -> void:
	add_to_group("projectiles")
	# Conectar la señal de colisión con un cuerpo (enemigo)
	body_entered.connect(_on_body_entered)
	
	# Destruir automáticamente después de cierto tiempo para no saturar la memoria
	var timer = get_tree().create_timer(lifetime)
	timer.timeout.connect(queue_free)

func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta

func _on_body_entered(body: Node2D) -> void:
	# Si choca con un enemigo, le hace daño, genera VFX y se destruye
	if body.is_in_group("enemies"):
		if is_area_damage:
			# Efecto de explosión en área
			var enemies = get_tree().get_nodes_in_group("enemies")
			for enemy in enemies:
				if is_instance_valid(enemy) and enemy is Node2D:
					var dist = global_position.distance_to(enemy.global_position)
					if dist <= explosion_radius:
						# Aplicar daño
						var health: HealthComponent = enemy.get_node_or_null("HealthComponent")
						if health:
							health.take_damage(damage)
						# Aplicar retroceso desde el punto de impacto
						if enemy.has_method("apply_knockback"):
							var knock_dir = (enemy.global_position - global_position).normalized()
							if knock_dir == Vector2.ZERO:
								knock_dir = direction
							enemy.apply_knockback(knock_dir * 180.0)
						# Aplicar efecto de estado
						if enemy.has_method("apply_status_effect"):
							if element == "Fuego":
								enemy.apply_status_effect("burning", 2.0)
							elif element == "Hielo":
								enemy.apply_status_effect("frozen", 3.0)
							elif element == "Rayo":
								enemy.apply_status_effect("stunned", 1.5)
			
			# Multiples explosiones de partículas para feedback visual
			for i in range(4):
				var particles = hit_particles_scene.instantiate()
				particles.global_position = global_position + Vector2(randf_range(-15, 15), randf_range(-15, 15))
				get_tree().current_scene.add_child(particles)
		else:
			# Daño unitario tradicional
			var particles = hit_particles_scene.instantiate()
			particles.global_position = global_position
			get_tree().current_scene.add_child(particles)
			
			if body.has_method("apply_knockback"):
				body.apply_knockback(direction * 160.0)
				
			var health: HealthComponent = body.get_node_or_null("HealthComponent")
			if health:
				health.take_damage(damage)
				
			if body.has_method("apply_status_effect"):
				if element == "Fuego":
					body.apply_status_effect("burning", 2.0)
				elif element == "Hielo":
					body.apply_status_effect("frozen", 3.0)
				elif element == "Rayo":
					body.apply_status_effect("stunned", 1.5)
				
		queue_free()

