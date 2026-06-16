# main.gd
extends Node2D

@export var normal_enemy_scene: PackedScene
@export var fast_enemy_scene: PackedScene
@export var tank_enemy_scene: PackedScene

@export var experience_altar_scene: PackedScene
@export var card_altar_scene: PackedScene
@export var shockwave_altar_scene: PackedScene
@export var speed_boost_altar_scene: PackedScene

@export_group("Background")
## Color del fondo durante el juego normal. Ajusta el brillo de la textura.
@export var background_modulate: Color = Color(0.12, 0.16, 0.12)
## Color del fondo en la Dimensión del Vacío.
@export var background_void_modulate: Color = Color(0.25, 0.08, 0.32)

@onready var spawn_timer: Timer = $SpawnTimer
@onready var player: Node2D = $Player
# No HUD internal node references here (handled by res://scenes/ui/hud.gd)
var portal_scene = preload("res://scenes/portal/portal.tscn")


var card_pool: Array[Card] = []

# Variables del Panel de Dev (controladas por el dev_panel modular)
var dev_hand_size: int = 6
var dev_duration_mult: float = 1.0
var dev_enemy_hp_mult: float = 1.0
var max_enemy_limit: int = 40

# --- PROCEDURAL MAP GENERATION & DIMENSION PERSISTENCE ---
# Dictionary tracking already generated chunks by key "X_Y" to prevent double-spawning.
var spawned_altar_chunks: Dictionary = {}
# Size of chunk grid elements. Lowered from 900.0 to 450.0 to check and generate chunks more frequently as player moves.
const CHUNK_SIZE = 450.0
# Storage arrays to temporarily hold normal map entities (altars, gems, portals) 
# and deactivate them while the player is inside the Void Dimension.
var hidden_altars: Array = []
var hidden_gems: Array = []
var hidden_portals: Array = []

# Variables de Meta-Progresión
var total_fragments: int = 0
var run_fragments: int = 0
var unlocked_nodes: Array = []
var node_configs: Dictionary = {}

# Módulos de UI y Persistencia
var meta_menu = null
var game_over_hud = null
var dev_panel = null
var start_menu = null
var pause_menu = null

# Estado de la Dimensión del Vacío
var is_in_void_dimension: bool = false
var void_time_left: float = 0.0
const VOID_DURATION = 25.0
var active_portal: Node2D = null

func _ready() -> void:
	# 1. Aplicar color del fondo configurado en el inspector
	$Background.modulate = background_modulate
	
	# 2. Cargar las mejoras desde disco
	_load_upgrades_from_disk()
	
	# 2. Cargar datos guardados globales de meta-progresión
	var progress = SaveManager.load_progression()
	total_fragments = progress.total_fragments
	unlocked_nodes = progress.unlocked_nodes
	
	# 3. Inicializar los controladores modulares de la interfaz
	_setup_game_over_hud()
	_setup_meta_menu()
	_setup_dev_panel()
	_setup_start_menu()
	_setup_pause_menu()
	
	# 4. Cargar pool de cartas
	_load_card_pool()
	
	# 5. Conectar señales del temporizador de enemigos
	spawn_timer.timeout.connect(_spawn_enemy)
	
	# Asegurarnos de que el jugador existe
	if not player:
		player = get_tree().get_first_node_in_group("player")
		
	# Conectar señales del jugador y HUD
	if player:
		player.level_up_triggered.connect(_on_player_level_up_triggered)
		player.died.connect(_on_run_finished)
		
		# Inicializar el HUD modular
		$HUD.initialize(player)
		$HUD.card_option_selected.connect(_on_hud_card_option_selected)
			
	# Generar altares iniciales
	if player:
		spawned_altar_chunks["0_0"] = true
		call_deferred("_spawn_initial_altars")
		
	# Pausar de inicio y abrir start menu
	get_tree().paused = true
	if start_menu:
		start_menu.visible = true

func _physics_process(delta: float) -> void:
	if is_in_void_dimension:
		# Tick down the Void Dimension survival timer.
		void_time_left = max(0.0, void_time_left - delta)
		$HUD.show_void_timer(void_time_left)
		if void_time_left <= 0.0:
			_exit_void_dimension()
		# IMPORTANT: Exit early. We disable all procedural grid chunk generation
		# while inside the Void Dimension to avoid spawning normal map items/portals in the background.
		return

	if not player:
		return
		
	var cx = floor(player.global_position.x / CHUNK_SIZE)
	var cy = floor(player.global_position.y / CHUNK_SIZE)
	
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var tx = cx + dx
			var ty = cy + dy
			var key = str(tx) + "_" + str(ty)
			
			if not spawned_altar_chunks.has(key):
				spawned_altar_chunks[key] = true
				if randf() < 0.20:
					if randf() < 0.30:
						_spawn_portal_in_chunk(tx, ty)
					else:
						_spawn_altar_in_chunk(tx, ty)

func _spawn_altar_in_chunk(tx: int, ty: int) -> void:
	if not player:
		return
		
	var altar_scenes = [
		experience_altar_scene,
		card_altar_scene,
		shockwave_altar_scene,
		speed_boost_altar_scene
	]
	
	# Filtrar escenas nulas por seguridad
	var valid_scenes = []
	for s in altar_scenes:
		if s:
			valid_scenes.append(s)
			
	if valid_scenes.is_empty():
		return
		
	var rx = tx * CHUNK_SIZE + randf() * CHUNK_SIZE
	var ry = ty * CHUNK_SIZE + randf() * CHUNK_SIZE
	var pos = Vector2(rx, ry)
	
	var dist = pos.distance_to(player.global_position)
	if dist < 400.0 or dist > 900.0:
		return
		
	var selected_scene = valid_scenes[randi() % valid_scenes.size()]
	var altar = selected_scene.instantiate()
	altar.global_position = pos
	add_child(altar)

func _spawn_initial_altars() -> void:
	if not player:
		return
		
	if experience_altar_scene:
		var altar_1 = experience_altar_scene.instantiate()
		altar_1.global_position = player.global_position + Vector2(250, -100)
		add_child(altar_1)
		
	if shockwave_altar_scene:
		var altar_2 = shockwave_altar_scene.instantiate()
		altar_2.global_position = player.global_position + Vector2(-280, 120)
		add_child(altar_2)


func _load_upgrades_from_disk() -> void:
	node_configs.clear()
	var path = "res://resources/upgrades/"
	var dir = DirAccess.open(path)
	if dir:
		dir.list_dir_begin()
		var file_name = dir.get_next()
		while file_name != "":
			if not dir.current_is_dir() and file_name.ends_with(".tres"):
				var upgrade = load(path + file_name) as MetaUpgrade
				if upgrade:
					node_configs[upgrade.id] = {
						"name": upgrade.name,
						"desc": upgrade.description,
						"cost": upgrade.cost,
						"pos": upgrade.pos,
						"prereqs": upgrade.prereqs,
						"icon": upgrade.icon
					}
			file_name = dir.get_next()
		dir.list_dir_end()
		print("[DEV] Cargadas %d mejoras desde disco." % node_configs.size())
	else:
		print("[ERROR] No se pudo abrir la ruta de mejoras: ", path)

func _load_card_pool() -> void:
	card_pool.clear()
	card_pool.append(preload("res://resources/instances/normal_card.tres"))
	card_pool.append(preload("res://resources/instances/area_card.tres"))
	
	if "unlock_fire" in unlocked_nodes:
		card_pool.append(preload("res://resources/instances/fire_card.tres"))
		card_pool.append(preload("res://resources/instances/ice_card.tres"))
	if "unlock_magnet" in unlocked_nodes:
		card_pool.append(preload("res://resources/instances/magnet_card.tres"))
	if "unlock_shield" in unlocked_nodes:
		card_pool.append(preload("res://resources/instances/shield_card.tres"))
		card_pool.append(preload("res://resources/instances/energy_balls_card.tres"))
	if "unlock_lightning_card" in unlocked_nodes:
		card_pool.append(preload("res://resources/instances/lightning_card.tres"))

func _spawn_enemy() -> void:
	if not player:
		return
		
	if get_tree().get_nodes_in_group("enemies").size() >= max_enemy_limit:
		return
		
	var random_angle: float = randf() * (2.0 * PI)
	var spawn_distance: float = randf_range(750.0, 950.0)
	var spawn_position: Vector2 = player.global_position + Vector2.RIGHT.rotated(random_angle) * spawn_distance
	
	var available_types = [0]
	if "unlock_fast_enemy" in unlocked_nodes:
		available_types.append(1)
	if "unlock_tank_enemy" in unlocked_nodes:
		available_types.append(2)
		
	var enemy_type = available_types[randi() % available_types.size()]
	
	var scene_to_spawn = normal_enemy_scene
	if enemy_type == 1:
		scene_to_spawn = fast_enemy_scene
	elif enemy_type == 2:
		scene_to_spawn = tank_enemy_scene
		
	if not scene_to_spawn:
		return
		
	var enemy = scene_to_spawn.instantiate()
	enemy.global_position = spawn_position
	add_child(enemy)
	
	if enemy.has_method("configure_type"):
		enemy.configure_type(enemy_type)

		
	var health = enemy.get_node_or_null("HealthComponent")
	if health:
		health.died.connect(func(): _on_enemy_killed(enemy_type))
		health.max_health *= dev_enemy_hp_mult
		health.current_health = health.max_health
		enemy.health_bar.max_value = health.max_health
		enemy.health_bar.value = health.current_health
		
	if is_in_void_dimension:
		enemy.sprite.modulate = Color(0.9, 0.2, 0.9)
		enemy.speed *= 1.4
		enemy.damage *= 1.5
		if health:
			health.max_health *= 1.3
			health.current_health = health.max_health
			enemy.health_bar.max_value = health.max_health
			enemy.health_bar.value = health.current_health
			
		var bar_fill = enemy.health_bar.get_theme_stylebox("fill")
		if bar_fill:
			var unique_fill = bar_fill.duplicate()
			unique_fill.bg_color = Color(0.8, 0.1, 0.8)
			enemy.health_bar.add_theme_stylebox_override("fill", unique_fill)

# Level Up
func _on_player_level_up_triggered() -> void:
	get_tree().paused = true
	
	var selected_options: Array[Card] = []
	var pool_indices = range(card_pool.size())
	pool_indices.shuffle()
	
	for i in range(min(3, pool_indices.size())):
		selected_options.append(card_pool[pool_indices[i]])
		
	$HUD.show_level_up_options(selected_options)

func _on_hud_card_option_selected(card: Card) -> void:
	if player:
		player.discard_pile.append(card)
		player.deck_state_changed.emit(player.deck.size(), player.discard_pile.size())
	get_tree().paused = false

# Setup de Módulos UI
func _setup_game_over_hud() -> void:
	var hud_script = preload("res://scenes/ui/game_over_hud.gd")
	game_over_hud = PanelContainer.new()
	game_over_hud.set_script(hud_script)
	$HUD.add_child(game_over_hud)
	game_over_hud.setup_hud()
	
	game_over_hud.retry_pressed.connect(_start_new_run)
	game_over_hud.upgrades_pressed.connect(func():
		game_over_hud.visible = false
		if meta_menu:
			meta_menu.update_state(unlocked_nodes, total_fragments)
			meta_menu.visible = true
	)

func _setup_meta_menu() -> void:
	var menu_script = preload("res://scenes/ui/meta_menu.gd")
	meta_menu = Panel.new()
	meta_menu.set_script(menu_script)
	$HUD.add_child(meta_menu)
	meta_menu.setup_menu(node_configs, unlocked_nodes, total_fragments)
	
	meta_menu.play_pressed.connect(func():
		meta_menu.visible = false
		if start_menu:
			start_menu.update_fragments(total_fragments)
			start_menu.visible = true
	)
	meta_menu.upgrade_purchased.connect(_on_upgrade_purchased)

func _setup_start_menu() -> void:
	var start_script = preload("res://scenes/ui/start_menu.gd")
	start_menu = Panel.new()
	start_menu.set_script(start_script)
	$HUD.add_child(start_menu)
	start_menu.setup_menu(total_fragments)
	
	start_menu.play_pressed.connect(_start_new_run)
	start_menu.upgrades_pressed.connect(func():
		start_menu.visible = false
		if meta_menu:
			meta_menu.update_state(unlocked_nodes, total_fragments)
			meta_menu.visible = true
	)
	start_menu.exit_pressed.connect(func(): get_tree().quit())

func _setup_pause_menu() -> void:
	var pause_script = preload("res://scenes/ui/pause_menu.gd")
	pause_menu = PanelContainer.new()
	pause_menu.set_script(pause_script)
	$HUD.add_child(pause_menu)
	pause_menu.setup_menu()
	
	pause_menu.resume_pressed.connect(_toggle_pause)
	pause_menu.menu_pressed.connect(func():
		_toggle_pause() # Unpause
		_cleanup_gameplay_entities()
		if start_menu:
			start_menu.update_fragments(total_fragments)
			start_menu.visible = true
		if meta_menu: meta_menu.visible = false
		if game_over_hud: game_over_hud.visible = false
		get_tree().paused = true
	)
	pause_menu.exit_pressed.connect(func(): get_tree().quit())

func _toggle_pause() -> void:
	var new_pause = not get_tree().paused
	get_tree().paused = new_pause
	if pause_menu:
		pause_menu.visible = new_pause

func _cleanup_gameplay_entities() -> void:
	is_in_void_dimension = false
	if $HUD:
		$HUD.hide_void_timer()
	$Background.modulate = background_modulate
	spawn_timer.wait_time = 1.2
	
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy): enemy.queue_free()
	for gem in get_tree().get_nodes_in_group("experience_gems"):
		if is_instance_valid(gem): gem.queue_free()
	for altar in get_tree().get_nodes_in_group("altars"):
		if is_instance_valid(altar): altar.queue_free()
	for proj in get_tree().get_nodes_in_group("projectiles"):
		if is_instance_valid(proj): proj.queue_free()
	for portal in get_tree().get_nodes_in_group("portals"):
		if is_instance_valid(portal): portal.queue_free()

func _spawn_portal_in_chunk(tx: int, ty: int) -> void:
	if not portal_scene or not player:
		return
		
	var rx = tx * CHUNK_SIZE + randf() * CHUNK_SIZE
	var ry = ty * CHUNK_SIZE + randf() * CHUNK_SIZE
	var pos = Vector2(rx, ry)
	
	var dist = pos.distance_to(player.global_position)
	if dist < 400.0 or dist > 900.0:
		return
		
	var portal = portal_scene.instantiate()
	portal.global_position = pos
	add_child(portal)
	
	portal.player_entered.connect(_enter_void_dimension)

# Instantiates and places a functional Void Portal 200px to the right of the player.
# This is a testing utility invoked from the Developer Panel (F1).
func _spawn_portal_near_player() -> void:
	if not portal_scene or not player:
		return
		
	var pos = player.global_position + Vector2(200.0, 0.0)
	var portal = portal_scene.instantiate()
	portal.global_position = pos
	add_child(portal)
	
	# Connect the entry signal so walking into it triggers the dimension travel.
	portal.player_entered.connect(_enter_void_dimension)
	print("[DEV] Portal invocado manualmente a 200px a la derecha del jugador.")

# Safely disables a scene entity (like an altar, portal, or gem).
# It hides the node and deactivates any Area2D monitoring/colisions so the player 
# cannot trigger actions or attract gems while they are inactive.
func _disable_entity(entity: Node2D) -> void:
	if not is_instance_valid(entity):
		return
	entity.visible = false
	
	# If the entity itself is an Area2D (e.g. experience_gem), disable its detection properties.
	if entity is Area2D:
		entity.monitoring = false
		entity.monitorable = false
		
	# If the entity has a child Area2D named "Area2D" (e.g. altars or portals), disable it.
	var area = entity.get_node_or_null("Area2D")
	if area and area is Area2D:
		area.monitoring = false
		area.monitorable = false

# Safely re-enables a previously disabled scene entity.
# It makes the node visible and restores all Area2D monitoring and collisions.
func _enable_entity(entity: Node2D) -> void:
	if not is_instance_valid(entity):
		return
	entity.visible = true
	
	if entity is Area2D:
		entity.monitoring = true
		entity.monitorable = true
		
	var area = entity.get_node_or_null("Area2D")
	if area and area is Area2D:
		area.monitoring = true
		area.monitorable = true

# Iterates through all normal map interactive nodes, disables them, and stores
# their references in temporary arrays so they can be restored when returning.
func _hide_normal_map_entities() -> void:
	hidden_altars.clear()
	hidden_gems.clear()
	hidden_portals.clear()
	
	# Hide all Altars
	for altar in get_tree().get_nodes_in_group("altars"):
		_disable_entity(altar)
		hidden_altars.append(altar)
		
	# Hide all scattered Experience Gems
	for gem in get_tree().get_nodes_in_group("experience_gems"):
		_disable_entity(gem)
		hidden_gems.append(gem)
		
	# Hide all other Portals
	for portal in get_tree().get_nodes_in_group("portals"):
		_disable_entity(portal)
		hidden_portals.append(portal)

# Cleans up the Void Dimension leftovers and restores the saved normal map entities.
func _restore_normal_map_entities() -> void:
	# 1. CLEAN UP VOID GEMS: Any gem currently in the "experience_gems" group that is 
	#    NOT present in our hidden_gems array was spawned during the Void Dimension.
	#    We delete them here so they don't leak back into the normal map.
	for gem in get_tree().get_nodes_in_group("experience_gems"):
		if not gem in hidden_gems:
			if is_instance_valid(gem):
				gem.queue_free()
				
	# 2. RESTORE NORMAL ENTITIES: Restore visibility and collisions for all hidden objects.
	for altar in hidden_altars:
		_enable_entity(altar)
		
	for gem in hidden_gems:
		_enable_entity(gem)
		
	for portal in hidden_portals:
		_enable_entity(portal)
		
	# Clear the temporary lists
	hidden_altars.clear()
	hidden_gems.clear()
	hidden_portals.clear()

# Starts the transition and transfers the player into the Void Dimension.
func _enter_void_dimension(portal: Node2D) -> void:
	if is_in_void_dimension:
		return
		
	is_in_void_dimension = true
	void_time_left = VOID_DURATION
	active_portal = portal
	
	# 1. Play the incoming spiral transition (winds IN). We await it so the screen 
	#    is fully obscured before swapping scene contents behind the curtain.
	await $HUD.play_transition(true, 0.5)
	
	# 2. Apply dimension changes (behind the transition curtain)
	$HUD.show_void_timer(void_time_left)
	# Modulate background to a dark void purple color
	$Background.modulate = background_void_modulate
	
	# Hide all normal map items and progress (altars, gems, portals)
	_hide_normal_map_entities()
	
	# Instantly delete any remaining active normal enemies from the map
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy):
			enemy.queue_free()
			
	# Speed up the enemy spawn timer for frantic void combat (spawn every 0.8s)
	spawn_timer.wait_time = 0.8
	spawn_timer.start()
	
	# 3. Play the outgoing spiral transition (winds OUT) to reveal the Void Dimension.
	await $HUD.play_transition(false, 0.5)
	
	print("[DEV] Entrando en la Dimensión del Vacío. Sobrevive 25 segundos!")

# Starts the transition and returns the player back to the normal map.
func _exit_void_dimension() -> void:
	if not is_in_void_dimension:
		return
		
	is_in_void_dimension = false
	
	# 1. Play the incoming spiral transition (winds IN).
	await $HUD.play_transition(true, 0.5)
	
	# 2. Restore normal dimension attributes (behind the curtain)
	$HUD.hide_void_timer()
	# Reset background to normal dark green color
	$Background.modulate = background_modulate
	
	# Delete all remaining Void Dimension enemies
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy):
			enemy.queue_free()
			
	# Restore normal map entities and clean up leftover void gems
	_restore_normal_map_entities()
	
	# Restore normal enemy spawn timer (spawn every 1.2s)
	spawn_timer.wait_time = 1.2
	spawn_timer.start()
	
	# Deactivate the portal used to enter the Void (closes it permanently)
	if is_instance_valid(active_portal):
		active_portal.is_active = false
		
	active_portal = null
	
	# 3. Play the outgoing spiral transition (winds OUT) to reveal the restored normal map.
	await $HUD.play_transition(false, 0.5)
	
	print("[DEV] Has sobrevivido en el Vacío. Regresando a la dimensión normal.")

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		# Solo pausar si estamos jugando activamente
		if start_menu and not start_menu.visible:
			if meta_menu and not meta_menu.visible:
				if game_over_hud and not game_over_hud.visible:
					_toggle_pause()

func _setup_dev_panel() -> void:
	var dev_script = preload("res://scenes/ui/dev_panel.gd")
	dev_panel = PanelContainer.new()
	dev_panel.set_script(dev_script)
	$HUD.add_child(dev_panel)
	
	var current_pmax = player.health_component.max_health if player else 20.0
	var is_inv = player.is_invulnerable if player else false
	dev_panel.setup_dev_panel(current_pmax, is_inv)
	
	# Conectar señales del panel de dev
	dev_panel.hand_size_changed.connect(func(val):
		dev_hand_size = val
		if player: player.max_hand_size = dev_hand_size
	)
	dev_panel.duration_mult_changed.connect(func(val):
		dev_duration_mult = val
		if player: player.dev_card_duration_multiplier = dev_duration_mult
	)
	dev_panel.enemy_hp_mult_changed.connect(func(val):
		dev_enemy_hp_mult = val
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(enemy):
				var hp = enemy.get_node_or_null("HealthComponent")
				if hp:
					var old_pct = hp.current_health / hp.max_health
					enemy.configure_type(enemy.type)
					hp.max_health *= dev_enemy_hp_mult
					hp.current_health = hp.max_health * old_pct
					enemy.health_bar.max_value = hp.max_health
					enemy.health_bar.value = hp.current_health
	)
	dev_panel.enemy_limit_changed.connect(func(val): max_enemy_limit = val)
	dev_panel.player_max_hp_changed.connect(func(amount):
		if player and player.health_component:
			var hp = player.health_component
			var new_max = clamp(hp.max_health + amount, 5.0, 200.0)
			var old_pct = hp.current_health / hp.max_health
			hp.max_health = new_max
			hp.current_health = new_max * old_pct
			hp.health_changed.emit(hp.current_health, new_max)
			dev_panel.update_player_hp_label(new_max)
	)
	dev_panel.invulnerability_toggled.connect(func(val):
		if player: player.is_invulnerable = val
	)
	dev_panel.add_xp_requested.connect(func(val):
		if player: player.add_experience(val)
	)
	dev_panel.level_up_requested.connect(func():
		if player: player._level_up()
	)
	dev_panel.heal_player_requested.connect(func():
		if player and player.health_component:
			player.health_component.heal(player.health_component.max_health)
	)
	dev_panel.add_gems_requested.connect(func(amount):
		total_fragments += amount
		if meta_menu:
			meta_menu.update_state(unlocked_nodes, total_fragments)
		SaveManager.save_progression(total_fragments, unlocked_nodes)
	)
	dev_panel.spawn_portal_requested.connect(_spawn_portal_near_player)

# Compra de Mejoras
func _on_upgrade_purchased(node_id: String) -> void:
	var config = node_configs[node_id]
	if node_id in unlocked_nodes:
		return
		
	# Verificar prerequisitos
	var prereqs_met = true
	for prereq in config.prereqs:
		if not prereq in unlocked_nodes:
			prereqs_met = false
			break
			
	if not prereqs_met:
		meta_menu.show_purchase_error(node_id, "❌ BLOQUEADO: Requiere el nodo anterior.")
		return
		
	if total_fragments < config.cost:
		meta_menu.show_purchase_error(node_id, "❌ NO HAY FRAGMENTOS SUFICIENTES (Faltan %d 💎)" % (config.cost - total_fragments))
		return
		
	# Efectuar compra y persistir
	total_fragments -= config.cost
	unlocked_nodes.append(node_id)
	SaveManager.save_progression(total_fragments, unlocked_nodes)
	
	_load_card_pool()
	meta_menu.update_state(unlocked_nodes, total_fragments)

# Ciclo de Reinicio
func _on_enemy_killed(enemy_type: int) -> void:
	var reward = 1
	if enemy_type == 2:
		reward = 3
	run_fragments += reward
	print("[DEV] Enemigo derrotado. Fragmentos obtenidos en esta run: ", run_fragments)

func _on_run_finished() -> void:
	if game_over_hud.visible:
		return
		
	get_tree().paused = true
	
	# Guardar total de fragmentos acumulados
	total_fragments += run_fragments
	SaveManager.save_progression(total_fragments, unlocked_nodes)
	
	# Mostrar pantalla de Game Over modular
	var player_lvl = player.current_level if player else 1
	game_over_hud.show_screen(player_lvl, run_fragments, total_fragments)

func _start_new_run() -> void:
	# 1. Animación de entrada de la espiral
	await $HUD.play_transition(true, 0.55)
	
	print("[DEV] Iniciando nueva partida modular...")
	
	# 2. Limpieza de entidades en juego
	_cleanup_gameplay_entities()
		
	run_fragments = 0
	
	# 3. Configurar stats de mejoras permanentes en el jugador
	if player:
		var base_max_hp = 20.0
		var base_speed = 220.0
		
		if "hp_1" in unlocked_nodes: base_max_hp += 5.0
		if "hp_2" in unlocked_nodes: base_max_hp += 10.0
		if "speed_1" in unlocked_nodes: base_speed += 20.0
		
		player.speed = base_speed
		if player.health_component:
			player.health_component.max_health = base_max_hp
			player.health_component.current_health = base_max_hp
			player.health_component.health_changed.emit(base_max_hp, base_max_hp)
			
		player.current_xp = 0.0
		player.xp_to_next_level = 5.0
		player.current_level = 1
		player.xp_changed.emit(0.0, 5.0)
		player.level_changed.emit(1)
		player.active_effects.clear()
		player.continuous_effects_changed.emit(player.active_effects)
		
		player.global_position = Vector2.ZERO
		player.max_hand_size = dev_hand_size
		player._initialize_deck()
		
	# 4. Recargar piscina de cartas, chunks procedurales e iniciales
	_load_card_pool()
	spawned_altar_chunks.clear()
	spawned_altar_chunks["0_0"] = true
	_spawn_initial_altars()
	
	# 5. Inicializar HUD
	$HUD.initialize(player)
	
	# 6. Actualizar etiquetas de vida en el panel de dev
	if dev_panel and player:
		dev_panel.update_player_hp_label(player.health_component.max_health)
		
	# 7. Ocultar menús y despausar
	if start_menu: start_menu.visible = false
	if pause_menu: pause_menu.visible = false
	if meta_menu: meta_menu.visible = false
	if game_over_hud: game_over_hud.visible = false
	
	get_tree().paused = false
	
	# 8. Animación de salida de la espiral
	await $HUD.play_transition(false, 0.55)
