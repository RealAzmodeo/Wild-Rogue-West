# player.gd
extends CharacterBody2D

# Señales para notificar al HUD del juego
signal xp_changed(current_xp: float, xp_to_next_level: float)
signal level_changed(new_level: int)
signal died

# Señales del sistema de cartas
signal deck_state_changed(deck_count: int, discard_count: int)
signal active_card_changed(card: Card)
signal active_card_tick(time_left: float, max_duration: float)
signal hand_changed(hand: Array[Card], active_index: int)
signal cooldown_tick(time_left: float, max_duration: float, state: int)
signal continuous_effects_changed(effects: Dictionary)
signal continuous_effects_tick(effects: Dictionary)
signal level_up_triggered()

enum DeckState {
	PLAYING,
	SHUFFLING,
	DRAWING
}

var shield_visual_script = preload("res://scenes/player/shield_visual.gd")
var energy_balls_visual_script = preload("res://scenes/player/energy_balls_visual.gd")

@export var speed: float = 220.0
@export var acceleration: float = 1600.0
@export var friction: float = 1400.0

# Referencia a la escena del proyectil para poder instanciarla
@export var projectile_scene: PackedScene

@onready var health_component: HealthComponent = $HealthComponent
@onready var weapon_timer: Timer = $WeaponTimer
@onready var sprite: Sprite2D = $Sprite2D
@onready var health_bar: ProgressBar = $HealthBar

var facing_direction: Vector2 = Vector2.RIGHT

# Variables para Feedback (Daño)
var original_color: Color

# Variables de Experiencia y Nivel
var current_xp: float = 0.0
var xp_to_next_level: float = 5.0
var current_level: int = 1

# Variables del Mazo y Cartas
var deck: Array[Card] = []
var discard_pile: Array[Card] = []
var hand: Array[Card] = []
var active_card_index: int = -1
var active_card: Card = null
var active_card_time_left: float = 0.0
var active_card_shots_left: int = 0

var max_hand_size: int = 6
var dev_card_duration_multiplier: float = 1.0
var is_invulnerable: bool = false

var current_deck_state: DeckState = DeckState.PLAYING
var cooldown_time_left: float = 0.0
var cooldown_max: float = 0.0

var active_effects: Dictionary = {} # Contiene: { "effect_name": { "time_left": float, "max_duration": float, "base_duration": float, "stacks": int } }

func _ready() -> void:
	# Guardar el color original para el destello
	original_color = sprite.modulate
	
	# Conectar muerte del jugador y cambios de salud
	health_component.died.connect(_on_death)
	health_component.health_changed.connect(_on_health_changed)
	
	# Configurar el filtro de daño para el escudo
	health_component.damage_filter = _filter_damage
	
	# Configurar barra de vida inicial
	health_bar.max_value = health_component.max_health
	health_bar.value = health_component.current_health
	
	# Crear nodos visuales de los efectos programáticamente
	var shield_node = Node2D.new()
	shield_node.set_script(shield_visual_script)
	shield_node.name = "ShieldVisual"
	add_child(shield_node)
	
	var energy_balls_node = Node2D.new()
	energy_balls_node.set_script(energy_balls_visual_script)
	energy_balls_node.name = "EnergyBallsVisual"
	add_child(energy_balls_node)
	
	# Inicializar el Mazo de Cartas
	_initialize_deck()
	
	# Conectar el temporizador del arma automática
	weapon_timer.timeout.connect(_shoot_automatic)
	
	# Emitir valores iniciales de experiencia para el HUD
	xp_changed.emit(current_xp, xp_to_next_level)
	level_changed.emit(current_level)

func _process(delta: float) -> void:
	# Tick de efectos continuos
	var effects_to_remove = []
	for effect_name in active_effects.keys():
		var effect = active_effects[effect_name]
		effect.time_left -= delta
		if effect.time_left <= 0.0:
			effects_to_remove.append(effect_name)
			
	if not effects_to_remove.is_empty():
		for effect_name in effects_to_remove:
			active_effects.erase(effect_name)
		continuous_effects_changed.emit(active_effects)
		
	if not active_effects.is_empty():
		continuous_effects_tick.emit(active_effects)

	# Procesar mazo
	if current_deck_state == DeckState.PLAYING:
		# Procesar el tiempo restante de la carta activa
		if active_card:
			if active_card.max_shots <= 0:
				active_card_time_left -= delta
				active_card_tick.emit(max(0.0, active_card_time_left), active_card.duration)
				
				# Si la carta expira, pasar automáticamente a la siguiente
				if active_card_time_left <= 0.0:
					_advance_hand()
	else:
		# Procesar el tiempo de vulnerabilidad (cooldown)
		cooldown_time_left -= delta
		cooldown_tick.emit(max(0.0, cooldown_time_left), cooldown_max, current_deck_state)
		
		if cooldown_time_left <= 0.0:
			_on_cooldown_finished()

func _initialize_deck() -> void:
	# Pre-cargar las cartas iniciales básicas
	var normal = preload("res://resources/instances/normal_card.tres")
	var area = preload("res://resources/instances/area_card.tres")
	
	deck.clear()
	discard_pile.clear()
	
	# El mazo inicial consta de 5 Disparos Normales y 1 Disparo de Área
	for i in range(5):
		deck.append(normal)
	deck.append(area)
		
	# Mezclar mazo
	deck.shuffle()
	
	# Robar la primera mano de forma instantánea al iniciar
	_draw_hand_instant()

func _draw_hand_instant() -> void:
	hand.clear()
	for i in range(max_hand_size):
		if deck.is_empty():
			break
		hand.append(deck.pop_back())
	
	active_card_index = 0
	current_deck_state = DeckState.PLAYING
	_activate_current_card()

func _activate_current_card() -> void:
	if active_card_index < hand.size():
		var card = hand[active_card_index]
		if card.is_continuous:
			# Activar el efecto continuo
			activate_continuous_effect(card.continuous_type, card.duration)
			
			# Descartar inmediatamente la carta continua
			discard_pile.append(card)
			
			# Pasar de inmediato al siguiente índice de la mano
			active_card_index += 1
			_activate_current_card()
		else:
			active_card = card
			if active_card.max_shots > 0:
				active_card_shots_left = round(active_card.max_shots * dev_card_duration_multiplier)
			else:
				active_card_time_left = active_card.duration * dev_card_duration_multiplier
			weapon_timer.wait_time = active_card.attack_rate
			weapon_timer.start()
			
			# Emitir estados
			active_card_changed.emit(active_card)
			hand_changed.emit(hand, active_card_index)
			deck_state_changed.emit(deck.size(), discard_pile.size())
			
			if active_card.max_shots > 0:
				active_card_tick.emit(float(active_card_shots_left), float(active_card.max_shots))
			else:
				active_card_tick.emit(active_card_time_left, active_card.duration)
	else:
		# La mano se ha agotado. Debemos robar una nueva mano.
		weapon_timer.stop()
		active_card = null
		hand.clear()
		active_card_index = -1
		active_card_changed.emit(null)
		hand_changed.emit(hand, active_card_index)
		
		# Cooldown de robo o mezcla
		_trigger_draw_cooldown()

func _trigger_draw_cooldown() -> void:
	if deck.is_empty():
		if discard_pile.is_empty():
			_initialize_deck()
			return
		
		# Iniciar fase de Mezclado (2s)
		current_deck_state = DeckState.SHUFFLING
		cooldown_max = 2.0
		cooldown_time_left = cooldown_max
		cooldown_tick.emit(cooldown_time_left, cooldown_max, current_deck_state)
		deck_state_changed.emit(deck.size(), discard_pile.size())
	else:
		# Iniciar fase de Robo directo (2s)
		current_deck_state = DeckState.DRAWING
		cooldown_max = 2.0
		cooldown_time_left = cooldown_max
		cooldown_tick.emit(cooldown_time_left, cooldown_max, current_deck_state)
		deck_state_changed.emit(deck.size(), discard_pile.size())

func _advance_hand() -> void:
	# 1. Enviar la carta actual a la pila de descarte
	if active_card:
		discard_pile.append(active_card)
		active_card = null
	
	# 2. Avanzar el índice de la carta activa en la mano
	active_card_index += 1
	_activate_current_card()

func _on_cooldown_finished() -> void:
	if current_deck_state == DeckState.SHUFFLING:
		# 1. Mezclar el descarte y moverlo al mazo
		deck = discard_pile.duplicate()
		discard_pile.clear()
		deck.shuffle()
		
		# 2. Pasar a la fase de Robo (otros 2 segundos)
		current_deck_state = DeckState.DRAWING
		cooldown_max = 2.0
		cooldown_time_left = cooldown_max
		cooldown_tick.emit(cooldown_time_left, cooldown_max, current_deck_state)
		deck_state_changed.emit(deck.size(), discard_pile.size())
	elif current_deck_state == DeckState.DRAWING:
		# 1. Robar hasta max_hand_size cartas del mazo (o las que queden)
		hand.clear()
		for i in range(max_hand_size):
			if deck.is_empty():
				break
			hand.append(deck.pop_back())
			
		active_card_index = 0
		current_deck_state = DeckState.PLAYING
		_activate_current_card()

func activate_continuous_effect(effect_name: String, duration: float) -> void:
	if active_effects.has(effect_name):
		# Ya está activo, aplicamos diminishing returns sobre el tiempo añadido
		var effect = active_effects[effect_name]
		effect.stacks += 1
		
		var added_ratio = 0.05
		if effect.stacks == 1:
			added_ratio = 0.50
		elif effect.stacks == 2:
			added_ratio = 0.25
		elif effect.stacks == 3:
			added_ratio = 0.10
			
		var time_to_add = duration * added_ratio
		effect.time_left += time_to_add
		effect.max_duration += time_to_add
	else:
		# Primera vez que se activa
		active_effects[effect_name] = {
			"time_left": duration,
			"max_duration": duration,
			"base_duration": duration,
			"stacks": 0
		}
	
	# Emitir señal para notificar al HUD del cambio de efectos continuos
	continuous_effects_changed.emit(active_effects)
	continuous_effects_tick.emit(active_effects)

func has_active_effect(effect_name: String) -> bool:
	return active_effects.has(effect_name)

func _filter_damage(amount: float) -> float:
	if is_invulnerable:
		return 0.0
	if has_active_effect("shield"):
		# Destello azul para feedback de escudo
		sprite.modulate = Color(0.2, 0.6, 1.0, 1.0)
		var flash_tween = create_tween()
		flash_tween.tween_property(sprite, "modulate", original_color, 0.15)
		return 0.0
	return amount

func _on_health_changed(new_health: float, max_health: float) -> void:
	# Comprobar si ha recibido daño (la salud es menor que el valor actual de la barra)
	if new_health < health_bar.value:
		# Destello de daño en rojo para el jugador
		sprite.modulate = Color(1.0, 0.3, 0.3, 1.0)
		var flash_tween = create_tween()
		flash_tween.tween_property(sprite, "modulate", original_color, 0.15)
		
	health_bar.max_value = max_health
	health_bar.value = new_health

func add_experience(amount: float) -> void:
	current_xp += amount
	print("Experiencia obtenida: ", current_xp, "/", xp_to_next_level, " (Nivel ", current_level, ")")
	
	# Notificar a la UI del cambio de experiencia
	xp_changed.emit(current_xp, xp_to_next_level)
	
	if current_xp >= xp_to_next_level:
		_level_up()

func _level_up() -> void:
	current_xp = max(0.0, current_xp - xp_to_next_level)
	current_level += 1
	
	# La experiencia necesaria para subir de nivel escala (5, 8, 12, 18, 27...)
	xp_to_next_level = round(xp_to_next_level * 1.5)
	
	print("¡SUBISTE DE NIVEL! Ahora eres Nivel ", current_level, ". Próximo nivel requiere: ", xp_to_next_level)
	
	# Notificar del cambio de nivel y el ajuste de experiencia a la UI
	level_changed.emit(current_level)
	xp_changed.emit(current_xp, xp_to_next_level)
	
	# Feedback de subida de nivel:
	# 1. Curar completamente al jugador
	health_component.heal(health_component.max_health)
	
	# 2. Hacer un flash de color cian brillante por 0.4 segundos
	sprite.modulate = Color(0.0, 5.0, 5.0, 1.0)
	var level_tween = create_tween()
	level_tween.tween_property(sprite, "modulate", original_color, 0.4)
	
	# 3. Emitir señal para la selección de cartas en la interfaz
	level_up_triggered.emit()

func _physics_process(delta: float) -> void:
	# 1. Movimiento básico (WASD o Flechas)
	var input_dir: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	
	if input_dir != Vector2.ZERO:
		# Aplicar multiplicador de velocidad si el boost de velocidad está activo
		var effective_speed = speed * (1.6 if has_active_effect("speed_boost") else 1.0)
		velocity = velocity.move_toward(input_dir * effective_speed, acceleration * delta)
		facing_direction = input_dir.normalized()
		# Rotar ligeramente el sprite o voltearlo según la dirección
		sprite.flip_h = input_dir.x < 0
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
		
	move_and_slide()

func _shoot_automatic() -> void:
	if not active_card:
		return
		
	# Instanciar la escena específica de proyectil de la carta (o el default de respaldo)
	var proj_scene_to_instantiate = active_card.projectile_scene
	if not proj_scene_to_instantiate:
		proj_scene_to_instantiate = projectile_scene
		
	if not proj_scene_to_instantiate:
		return
		
	# Buscar el enemigo más cercano dentro del rango visible de la cámara
	var target_enemy = _find_closest_enemy_in_camera()
	
	if target_enemy:
		var shoot_dir = (target_enemy.global_position - global_position).normalized()
		
		# Instanciar el proyectil solo si hay un blanco visible
		var projectile = proj_scene_to_instantiate.instantiate()
		projectile.global_position = global_position
		projectile.direction = shoot_dir
		
		# Configurar el daño y elemento dinámicamente con los stats de la carta activa
		projectile.damage = active_card.damage
		projectile.element = active_card.element
			
		# Añadir el proyectil al nivel principal
		get_tree().current_scene.add_child(projectile)

		
	# Consumir tiro si la carta está limitada por cantidad de proyectiles (siempre, haya o no enemigo)
	if active_card.max_shots > 0:
		active_card_shots_left -= 1
		active_card_tick.emit(float(active_card_shots_left), float(active_card.max_shots))
		if active_card_shots_left <= 0:
			_advance_hand()

func _find_closest_enemy_in_camera() -> Node2D:
	var enemies = get_tree().get_nodes_in_group("enemies")
	if enemies.is_empty():
		return null
		
	var camera = get_node_or_null("Camera2D")
	var has_cam = camera != null
	var visible_rect = Rect2()
	if has_cam:
		var viewport_size = get_viewport_rect().size
		var half_size = (viewport_size / camera.zoom) / 2.0
		var cam_pos = camera.global_position
		visible_rect = Rect2(cam_pos - half_size, half_size * 2.0)
		
	var closest_enemy: Node2D = null
	var min_distance: float = 999999.0
	
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy is Node2D:
			# Filtrar enemigos que están fuera del rango visible de la cámara
			if has_cam and not visible_rect.has_point(enemy.global_position):
				continue
				
			var dist = global_position.distance_squared_to(enemy.global_position)
			if dist < min_distance:
				min_distance = dist
				closest_enemy = enemy
				
	return closest_enemy

func _on_death() -> void:
	print("¡El jugador ha muerto!")
	died.emit()
