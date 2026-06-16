# experience_gem.gd
extends Area2D

@export var experience_value: float = 1.0
@export var speed: float = 300.0

var player: Node2D = null
var is_attracted: bool = false

func _ready() -> void:
	add_to_group("experience_gems")
	# Conectamos la señal de detección de cuerpo (jugador)
	body_entered.connect(_on_body_entered)
	player = get_tree().get_first_node_in_group("player")

func _physics_process(delta: float) -> void:
	if not player:
		player = get_tree().get_first_node_in_group("player")
		return
		
	var dist = global_position.distance_to(player.global_position)
	
	# Determinar el radio de atracción.
	# Si el jugador tiene el imán activo, el radio es de 350. Si no, es pequeño (40).
	var attract_range = 40.0
	if player.has_method("has_active_effect") and player.has_active_effect("magnet"):
		attract_range = 350.0
		
	if dist < attract_range:
		is_attracted = true
		
	if is_attracted:
		# Moverse hacia el jugador
		var dir = (player.global_position - global_position).normalized()
		# Aumentar la velocidad si está muy cerca para un "snap" limpio
		var current_speed = speed * (1.5 if dist < 100.0 else 1.0)
		global_position += dir * current_speed * delta

func _on_body_entered(body: Node2D) -> void:
	# Si el objeto que nos toca es el jugador, le damos experiencia y nos destruimos
	if body.is_in_group("player") and body.has_method("add_experience"):
		body.add_experience(experience_value)
		queue_free()
