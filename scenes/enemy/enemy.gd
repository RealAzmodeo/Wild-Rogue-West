# enemy.gd
extends CharacterBody2D

@export var speed: float = 100.0
@export var damage: float = 1.0
@export var attack_rate: float = 0.8  # Tiempo en segundos entre golpes
@export var base_max_health: float = 10.0

@onready var health_component: HealthComponent = $HealthComponent
@onready var sprite: Sprite2D = $Sprite2D
@onready var health_bar: ProgressBar = $HealthBar

var player: Node2D = null
var player_in_attack_range: Node2D = null
var attack_cooldown: float = 0.0

enum EnemyType { NORMAL, RAPIDO, TANQUE }
var type: EnemyType = EnemyType.NORMAL

var status_effects: Dictionary = {}
var burn_tick_timer: float = 0.0

# Variables para Feedback (Daño y Retroceso)
var original_color: Color
var knockback_velocity: Vector2 = Vector2.ZERO

# Pre-cargar la gema de experiencia que soltará al morir
var experience_gem_scene = preload("res://scenes/experience_gem/experience_gem.tscn")

func _ready() -> void:
	# Añadir al grupo de enemigos
	add_to_group("enemies")
	
	# Inicializar salud desde base_max_health
	health_component.max_health = base_max_health
	health_component.current_health = base_max_health
	
	# Guardar el color original para el destello de daño
	original_color = sprite.modulate
	
	# Conectar muerte y cambios de salud
	health_component.died.connect(_on_death)
	health_component.health_changed.connect(_on_health_changed)
	
	# Configurar barra inicial (oculta por defecto)
	health_bar.max_value = health_component.max_health
	health_bar.value = health_component.current_health
	health_bar.visible = false
	
	# Buscar al jugador al iniciar
	player = get_tree().get_first_node_in_group("player")
	
	# Conectar el detector de contacto para atacar al jugador
	var hitbox_area: Area2D = $Hitbox
	hitbox_area.body_entered.connect(_on_hitbox_body_entered)
	hitbox_area.body_exited.connect(_on_hitbox_body_exited)


func _on_health_changed(new_health: float, max_health: float) -> void:
	health_bar.max_value = max_health
	health_bar.value = new_health
	
	# Mostrar la barra solo si ha recibido daño (salud menor al máximo)
	if new_health < max_health:
		health_bar.visible = true
		
		# Destello de daño (Damage Flash)
		# Ponemos el sprite blanco brillante y vuelve suavemente a su rojo original
		sprite.modulate = Color(5.0, 5.0, 5.0, 1.0)
		var flash_tween = create_tween()
		flash_tween.tween_property(sprite, "modulate", original_color, 0.12)

func apply_knockback(force: Vector2) -> void:
	# Establecer la fuerza de retroceso que empujará al enemigo
	knockback_velocity = force

func _physics_process(delta: float) -> void:
	# Si no hemos encontrado al jugador, intentamos buscarlo de nuevo
	if not player:
		player = get_tree().get_first_node_in_group("player")
		return
		
	# Procesar temporizadores de efectos de estado
	var effects_to_remove = []
	for effect_name in status_effects.keys():
		status_effects[effect_name] -= delta
		if status_effects[effect_name] <= 0.0:
			effects_to_remove.append(effect_name)
			
	if not effects_to_remove.is_empty():
		for effect_name in effects_to_remove:
			status_effects.erase(effect_name)
		_update_status_visuals()
		
	# Daño por quemadura (burning)
	if status_effects.has("burning"):
		burn_tick_timer += delta
		if burn_tick_timer >= 0.4:
			burn_tick_timer = 0.0
			# Aplicar daño directamente a través de health_component
			health_component.take_damage(0.5)
			
	# 1. Movimiento: Seguir al jugador en línea recta
	var direction = (player.global_position - global_position).normalized()
	
	# Reducir gradualmente la velocidad del retroceso por la fricción del suelo
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 550.0 * delta)
	
	# Calcular velocidad según efectos
	var current_speed = speed
	if status_effects.has("frozen"):
		current_speed *= 0.5
	if status_effects.has("stunned"):
		current_speed = 0.0
		
	# Velocidad final = movimiento normal + inercia de retroceso
	velocity = direction * current_speed + knockback_velocity
	
	# Voltear sprite según dirección
	if direction.x != 0:
		sprite.flip_h = direction.x < 0
		
	move_and_slide()
	
	# 2. Lógica de Ataque continuo mientras toca al jugador
	if attack_cooldown > 0.0:
		attack_cooldown -= delta
		
	if player_in_attack_range and attack_cooldown <= 0.0:
		# Si está aturdido (stunned), no ataca
		if not status_effects.has("stunned"):
			_attack_player()

func _attack_player() -> void:
	if not player_in_attack_range:
		return
		
	# Buscar el componente de salud del jugador
	var player_health = player_in_attack_range.get_node_or_null("HealthComponent")
	if player_health:
		player_health.take_damage(damage)
		attack_cooldown = attack_rate

func _on_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_in_attack_range = body

func _on_hitbox_body_exited(body: Node2D) -> void:
	if body == player_in_attack_range:
		player_in_attack_range = null

func configure_type(new_type: EnemyType) -> void:
	type = new_type
	# Base stats are defined in the scene files. We just ensure health is initialized correctly.
	health_component.max_health = base_max_health
	health_component.current_health = base_max_health
	health_bar.max_value = health_component.max_health
	health_bar.value = health_component.current_health
	original_color = sprite.modulate


func apply_status_effect(effect_name: String, duration: float) -> void:
	if status_effects.has(effect_name):
		status_effects[effect_name] = max(status_effects[effect_name], duration)
	else:
		status_effects[effect_name] = duration
	_update_status_visuals()

func _update_status_visuals() -> void:
	# El parpadeo de daño puede alternar esto temporalmente, pero el estado base se actualiza aquí
	if status_effects.has("stunned"):
		sprite.modulate = Color(1.0, 0.85, 0.2) # Amarillo/Dorado
	elif status_effects.has("frozen"):
		sprite.modulate = Color(0.4, 0.75, 1.0) # Azul hielo
	elif status_effects.has("burning"):
		sprite.modulate = Color(1.0, 0.4, 0.1) # Naranja fuego
	else:
		sprite.modulate = original_color

func _on_death() -> void:
	# Instanciar la gema de experiencia en la posición del enemigo al morir
	var gem = experience_gem_scene.instantiate()
	gem.global_position = global_position
	get_tree().current_scene.call_deferred("add_child", gem)
	
	# El enemigo desaparece al morir
	queue_free()
