# hud.gd
# This script manages all in-game Heads-Up Display (HUD) overlay elements,
# including the player's health/experience bars, level status, continuous buffs,
# card deck counts, hand container, level-up choices, and the transition shader.
extends CanvasLayer

# Signal emitted when the player selects a card option during level-up.
signal card_option_selected(card: Card)

# --- HUD NODE REFERENCES ---
@onready var xp_bar: ProgressBar = $XPBar
@onready var level_label: Label = $LevelLabel

# References for Card system UI
@onready var deck_label: Label = $CardHUD/MarginContainer/HBoxContainer/DeckContainer/VBox/DeckLabel
@onready var discard_label: Label = $CardHUD/MarginContainer/HBoxContainer/DiscardContainer/VBox/DiscardLabel
@onready var hand_container: HBoxContainer = $CardHUD/MarginContainer/HBoxContainer/HandArea/HandContainer
@onready var cooldown_overlay: PanelContainer = $CardHUD/MarginContainer/HBoxContainer/HandArea/CooldownOverlay
@onready var cooldown_label: Label = $CardHUD/MarginContainer/HBoxContainer/HandArea/CooldownOverlay/VBox/CooldownLabel
@onready var cooldown_bar: ProgressBar = $CardHUD/MarginContainer/HBoxContainer/HandArea/CooldownOverlay/VBox/CooldownBar

# References for player continuous powerups/buffs (e.g. Magnet, Shield)
@onready var active_effects_hud: PanelContainer = $ActiveEffectsHUD
@onready var effects_container: HBoxContainer = $ActiveEffectsHUD/MarginContainer/EffectsContainer

# Reference for Level Up choices overlay
@onready var level_up_hud: ColorRect = $LevelUpHUD
@onready var card_options_container: HBoxContainer = $LevelUpHUD/PanelContainer/VBox/CardOptionsContainer

# --- PRELOADED SCENES AND REFERENCES ---
# Scene representing a single visual Card in the hand or level-up screen.
var card_ui_scene = preload("res://scenes/ui/card_ui.tscn")
# Weak reference to the player node to fetch statistics during updates.
var player_ref: Node2D = null

# Programmatic label to show the warning survival timer inside the Void Dimension.
var void_timer_label: Label = null

# --- EDITOR VISUAL INTEGRATION ---
# These nodes are instanced inside main.tscn. Placing them in the scene tree
# instead of spawning them programmatically allows you to see them in Godot's
# 2D Viewport and customize their styling/shader parameters via the Inspector.
@onready var minimap: Control = $Minimap
@onready var transition_rect: ColorRect = $TransitionRect

func _ready() -> void:
	# Ensure the HUD (and its screen transition / menus) continues processing 
	# and rendering frames even if the main game tree is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_void_timer_label()

# Plays the spiral shader transition screen.
# - fade_in: If true, spiral winds IN (obscuring screen with purple color).
#            If false, spiral winds OUT (opening screen to reveal the game).
# - duration: Speed of the transition.
func play_transition(fade_in: bool, duration: float = 0.5) -> void:
	if not transition_rect or not transition_rect.material:
		return
		
	# CanvasLayers do not propagate layout bounds automatically.
	# We manually set the size of the transition rect to cover the current viewport.
	transition_rect.size = get_viewport().get_visible_rect().size
	transition_rect.visible = true
	
	# Move the transition ColorRect to the bottom of the children stack
	# to ensure it draws on top of all other HUD elements.
	move_child(transition_rect, get_child_count() - 1)
	
	var start_val = 0.0 if fade_in else 1.0
	var end_val = 1.0 if fade_in else 0.0
	
	# Assign the initial progress value to the shader material.
	transition_rect.material.set_shader_parameter("progress", start_val)
	
	# Tween the shader's progress parameter over the specified duration.
	var tween = create_tween()
	tween.tween_property(transition_rect.material, "shader_parameter/progress", end_val, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	# Block execution until the tween finishes. Callers can await this method.
	await tween.finished
	
	# Hide the rect when we wind out completely to save rendering performance.
	if not fade_in:
		transition_rect.visible = false

# Initializes HUD connections. Binds player stats events to our UI refresh methods.
func initialize(player: Node2D) -> void:
	if not player:
		return
		
	# Check if we are binding to a new player instance (e.g. after a restart).
	var first_init = (player_ref != player)
	player_ref = player
	
	# Inject player reference to the Minimap radar so it can track player global coordinates.
	if minimap:
		minimap.player_ref = player
		
	if first_init:
		# Connect player event signals
		player.xp_changed.connect(_on_player_xp_changed)
		player.level_changed.connect(_on_player_level_changed)
		
		# Connect deck and hand signals
		player.deck_state_changed.connect(_on_player_deck_state_changed)
		player.active_card_changed.connect(_on_player_active_card_changed)
		player.active_card_tick.connect(_on_player_active_card_tick)
		player.hand_changed.connect(_on_player_hand_changed)
		player.cooldown_tick.connect(_on_player_cooldown_tick)
		player.continuous_effects_changed.connect(_on_player_continuous_effects_changed)
		player.continuous_effects_tick.connect(_on_player_continuous_effects_tick)
	
	# Sync initial HUD state with player stats
	_on_player_xp_changed(player.current_xp, player.xp_to_next_level)
	_on_player_level_changed(player.current_level)
	
	_on_player_hand_changed(player.hand, player.active_card_index)
	_on_player_deck_state_changed(player.deck.size(), player.discard_pile.size())
	_on_player_continuous_effects_changed(player.active_effects)
	cooldown_overlay.visible = false

# --- PLAYER EXPERIENCE & STATS UPDATES ---

# Triggered when player earns experience gems. Updates the top blue progress bar.
func _on_player_xp_changed(current_xp: float, xp_to_next_level: float) -> void:
	xp_bar.max_value = xp_to_next_level
	xp_bar.value = current_xp

# Triggered when player levels up. Updates the text indicating current level.
func _on_player_level_changed(new_level: int) -> void:
	level_label.text = "NIVEL: " + str(new_level)

# Updates the counts of cards remaining in the Draw pile (Mazo) and Discard pile (Descarte).
func _on_player_deck_state_changed(deck_count: int, discard_count: int) -> void:
	deck_label.text = "MAZO\n" + str(deck_count)
	discard_label.text = "DESCARTE\n" + str(discard_count)

# Triggered when the player changes active card or plays a card.
func _on_player_active_card_changed(card: Card) -> void:
	if card:
		# If a card is active, hide the hand reloading/drawing overlay.
		cooldown_overlay.visible = false

# Ticks down the active duration bar displayed on top of the currently selected card.
func _on_player_active_card_tick(time_left: float, max_duration: float) -> void:
	if not player_ref:
		return
	var active_idx = player_ref.active_card_index
	if active_idx >= 0 and active_idx < hand_container.get_child_count():
		var card_ui = hand_container.get_child(active_idx)
		if card_ui.has_method("update_duration"):
			card_ui.update_duration(time_left, max_duration)

# Rebuilds the visual hand slot UI when cards are drawn, discarded, or played.
func _on_player_hand_changed(hand: Array[Card], active_index: int) -> void:
	# Clear previous card GUI nodes
	for child in hand_container.get_children():
		hand_container.remove_child(child)
		child.queue_free()
		
	# Populate hand area container with new Card nodes
	for i in range(hand.size()):
		var card = hand[i]
		var card_node = card_ui_scene.instantiate()
		hand_container.add_child(card_node)
		# Pass card metadata and check if it is the currently selected active card
		card_node.set_card_data(card, i == active_index)

# Displays the global reload overlay while player reshuffles discard pile or draws new cards.
# (Note: Player is vulnerable and cannot use cards during this time).
func _on_player_cooldown_tick(time_left: float, max_duration: float, state: int) -> void:
	cooldown_overlay.visible = true
	cooldown_bar.max_value = max_duration
	cooldown_bar.value = time_left
	
	if state == 1: # SHUFFLING
		cooldown_label.text = "🔄 MEZCLANDO DESCARTE... (VULNERABLE)"
	elif state == 2: # DRAWING
		cooldown_label.text = "🎴 ROBANDO NUEVA MANO... (VULNERABLE)"

# --- CONTINUOUS BUFFS / EFFECTS HUD ---

# Triggered when player buffs change (e.g. Shield gets picked up, Magnet expires).
func _on_player_continuous_effects_changed(effects: Dictionary) -> void:
	_update_effects_hud(effects)

# Ticks down the duration timers and bars for active continuous buffs.
func _on_player_continuous_effects_tick(effects: Dictionary) -> void:
	for effect_name in effects.keys():
		var data = effects[effect_name]
		var box = effects_container.get_node_or_null(effect_name)
		if box:
			var label: Label = box.get_node_or_null("Label")
			var bar: ProgressBar = box.get_node_or_null("Bar")
			
			var emoji = "✨"
			if effect_name == "shield":
				emoji = "🛡️"
			elif effect_name == "magnet":
				emoji = "🧲"
			elif effect_name == "energy_balls":
				emoji = "🔮"
				
			if label:
				label.text = emoji + " " + "%.1fs" % data.time_left
			if bar:
				bar.max_value = data.max_duration
				bar.value = data.time_left

# Dynamically updates the HBox containing active continuous buff indicators.
# It creates a small label + horizontal progress bar for each active effect.
func _update_effects_hud(effects: Dictionary) -> void:
	# Clean up UI elements for buffs that have expired/disappeared.
	for child in effects_container.get_children():
		if not effects.has(child.name):
			effects_container.remove_child(child)
			child.queue_free()
			
	if effects.is_empty():
		active_effects_hud.visible = false
		return
		
	active_effects_hud.visible = true
	
	# Instantiate visual bars for newly active effects.
	for effect_name in effects.keys():
		var data = effects[effect_name]
		if effects_container.has_node(effect_name):
			continue
			
		var box = HBoxContainer.new()
		box.name = effect_name
		box.add_theme_constant_override("separation", 6)
		
		var emoji = "✨"
		var color = Color.WHITE
		if effect_name == "shield":
			emoji = "🛡️"
			color = Color(0.2, 0.6, 1.0) # Light blue for shields
		elif effect_name == "magnet":
			emoji = "🧲"
			color = Color(0.1, 0.8, 0.4) # Emerald green for magnets
		elif effect_name == "energy_balls":
			emoji = "🔮"
			color = Color(0.9, 0.8, 0.1) # Amber yellow for energy balls
			
		var label = Label.new()
		label.name = "Label"
		label.text = emoji + " " + "%.1fs" % data.time_left
		label.add_theme_font_size_override("font_size", 10)
		box.add_child(label)
		
		var bar = ProgressBar.new()
		bar.name = "Bar"
		bar.custom_minimum_size = Vector2(60, 4)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.show_percentage = false
		bar.max_value = data.max_duration
		bar.value = data.time_left
		
		# Stylize buff bars with clean flat colors
		var bg_style = StyleBoxFlat.new()
		bg_style.bg_color = Color(0.1, 0.1, 0.1, 0.5)
		bg_style.set_corner_radius_all(2)
		bar.add_theme_stylebox_override("background", bg_style)
		
		var fill_style = StyleBoxFlat.new()
		fill_style.bg_color = color
		fill_style.set_corner_radius_all(2)
		bar.add_theme_stylebox_override("fill", fill_style)
		
		box.add_child(bar)
		effects_container.add_child(box)

# --- LEVEL UP CHOICE HUD ---

# Opens the level-up panel overlay, displaying the 3 random card options.
# Game is paused behind the scenes.
func show_level_up_options(options: Array[Card]) -> void:
	for child in card_options_container.get_children():
		card_options_container.remove_child(child)
		child.queue_free()
		
	for card in options:
		var card_node = card_ui_scene.instantiate()
		card_options_container.add_child(card_node)
		card_node.set_card_data(card, false)
		card_node.modulate = Color.WHITE
		card_node.target_modulate = Color.WHITE
		# Connect the select event to select callback
		card_node.card_clicked.connect(func(): _on_card_option_selected(card))
		
	level_up_hud.visible = true

# Callback when a card option is selected. Closes the UI and alerts main.gd.
func _on_card_option_selected(card: Card) -> void:
	level_up_hud.visible = false
	card_option_selected.emit(card)

# --- VOID DIMENSION SURVIVAL TIMER ---

# Programmatically configures the warning survival timer label inside the HUD.
func _setup_void_timer_label() -> void:
	void_timer_label = Label.new()
	void_timer_label.name = "VoidTimerLabel"
	void_timer_label.visible = false
	void_timer_label.anchors_preset = 5 # Top Center
	void_timer_label.anchor_left = 0.5
	void_timer_label.anchor_top = 0.0
	void_timer_label.anchor_right = 0.5
	void_timer_label.anchor_bottom = 0.0
	void_timer_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	void_timer_label.offset_left = -200
	void_timer_label.offset_top = 50
	void_timer_label.offset_right = 200
	void_timer_label.offset_bottom = 80
	
	void_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	void_timer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	void_timer_label.add_theme_font_size_override("font_size", 14)
	void_timer_label.add_theme_color_override("font_color", Color(0.95, 0.2, 0.95)) # Glowing Neon Purple
	void_timer_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	void_timer_label.add_theme_constant_override("shadow_offset_x", 2)
	void_timer_label.add_theme_constant_override("shadow_offset_y", 2)
	
	add_child(void_timer_label)

# Displays the survival warning timer. Called from main.gd physics tick.
func show_void_timer(time_left: float) -> void:
	if void_timer_label:
		void_timer_label.text = "⚠️ SOBREVIVE EN EL VACÍO: %.1fs ⚠️" % time_left
		void_timer_label.visible = true

# Hides the warning timer when returning to the normal map.
func hide_void_timer() -> void:
	if void_timer_label:
		void_timer_label.visible = false
