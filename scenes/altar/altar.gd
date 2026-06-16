# altar.gd
# Clase base compartida por todos los altares del mapa.
# Cada tipo de altar extiende esta clase y configura sus propias propiedades en _ready().
extends Node2D

enum AltarType {
	EXPERIENCE  = 0,
	CARD        = 1,
	SHOCKWAVE   = 2,
	SPEED_BOOST = 3
}

# Propiedades configuradas por cada subclase en su _ready()
var altar_type: int    = AltarType.EXPERIENCE
var zone_color: Color  = Color(1, 1, 1, 0.15)
var label_text: String = "ALTAR"
var altar_color: Color = Color(1, 1, 1)

# --- Tiempos de carga ---
const CHARGE_DURATION: float = 3.0   # Segundos para activarse
const CHARGE_DECAY: float    = 1.5   # Unidades/s que pierde la carga al salir del área

# --- Estado de carga ---
var _charge_progress: float  = 0.0
var _player_in_range: Node2D = null

# --- Configuración de efectos ---
const XP_AMOUNT: float             = 3.0
const SHOCKWAVE_RADIUS: float      = 250.0
const SHOCKWAVE_DAMAGE: float      = 15.0
const SPEED_BOOST_DURATION: float  = 8.0

# --- Nodos internos ---
@onready var _area: Area2D     = $Area2D
@onready var _sprite: Sprite2D = $Sprite2D
@onready var _label: Label     = $Label
@onready var _bar: ProgressBar = $ProgressBar

# Luz de ambiente creada en _ready
var _glow_light: PointLight2D = null
var _pulse_tween: Tween       = null


func _ready() -> void:
	add_to_group("altars")

	# Identidad visual (configurada por la subclase antes de super._ready())
	_sprite.modulate = altar_color
	_label.text      = altar_text()
	_label.modulate  = altar_color

	# VFX: luz pulsante de color alrededor del altar
	_create_glow_light()

	# Conectar detección del jugador
	_area.body_entered.connect(_on_body_entered)
	_area.body_exited.connect(_on_body_exited)

	# Barra de progreso: muestra la carga (oculta hasta que el jugador entre)
	_bar.max_value = CHARGE_DURATION
	_bar.value     = 0.0
	_bar.visible   = false
	# Colorear la barra con el color del altar
	var fill := _bar.get_theme_stylebox("fill")
	if fill:
		var s := fill.duplicate() as StyleBoxFlat
		s.bg_color = altar_color
		_bar.add_theme_stylebox_override("fill", s)


func altar_text() -> String:
	return label_text


func _process(delta: float) -> void:
	if _player_in_range and is_instance_valid(_player_in_range):
		# Jugador dentro: cargar
		_charge_progress = min(_charge_progress + delta, CHARGE_DURATION)
		_bar.value = _charge_progress
		if _charge_progress >= CHARGE_DURATION:
			_trigger()
	else:
		# Jugador fuera: drenar a CHARGE_DECAY unidades/s (no reset instantáneo)
		if _charge_progress > 0.0:
			_charge_progress = max(0.0, _charge_progress - CHARGE_DECAY * delta)
			_bar.value = _charge_progress
			if _charge_progress <= 0.0:
				_bar.visible = false


# --- Detección del jugador ---

func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	_player_in_range = body
	_bar.max_value   = CHARGE_DURATION
	_bar.value       = _charge_progress
	_bar.visible     = true


func _on_body_exited(body: Node2D) -> void:
	if body == _player_in_range:
		_player_in_range = null


# --- Activación ---

func _trigger() -> void:
	# Guardar referencia al jugador antes de cualquier limpieza
	var player := _player_in_range
	_player_in_range = null

	# 1. Aplicar el efecto al jugador
	_apply_effect(player if is_instance_valid(player) else _get_player())

	# 2. Spawn de un altar de reemplazo en un lugar alejado del mapa
	_spawn_replacement()

	# 3. Este altar desaparece
	queue_free()


func _get_player() -> Node2D:
	return get_tree().get_first_node_in_group("player")


# Instancia un altar del mismo tipo en una posición alejada del jugador (800–1400px).
func _spawn_replacement() -> void:
	if scene_file_path.is_empty():
		return
	var packed := load(scene_file_path) as PackedScene
	if not packed:
		return

	var player := _get_player()
	var origin  := player.global_position if is_instance_valid(player) else global_position

	# Buscar posición aleatoria en anillo 800-1400px del jugador, alejada del altar actual
	var new_pos: Vector2
	var attempts := 0
	while attempts < 20:
		var angle    := randf() * TAU
		var distance := randf_range(800.0, 1400.0)
		new_pos   = origin + Vector2(cos(angle), sin(angle)) * distance
		# Asegurarse de que no se solapa con el altar actual
		if new_pos.distance_to(global_position) > 300.0:
			break
		attempts += 1

	var new_altar := packed.instantiate()
	new_altar.global_position = new_pos
	get_tree().current_scene.add_child(new_altar)


# --- Efectos ---

func _apply_effect(player: Node2D) -> void:
	if not is_instance_valid(player):
		return
	match altar_type:
		AltarType.EXPERIENCE:
			_apply_experience(player)
		AltarType.CARD:
			_apply_card(player)
		AltarType.SHOCKWAVE:
			_apply_shockwave()
		AltarType.SPEED_BOOST:
			_apply_speed_boost(player)


func _apply_experience(player: Node2D) -> void:
	if player.has_method("add_experience"):
		player.add_experience(XP_AMOUNT)
		print("[Altar] Experiencia concedida: ", XP_AMOUNT)


func _apply_card(player: Node2D) -> void:
	if player.has_signal("level_up_triggered"):
		player.level_up_triggered.emit()
		print("[Altar] Altar de Cartas activado.")


func _apply_shockwave() -> void:
	print("[Altar] Onda de choque! Radio: ", SHOCKWAVE_RADIUS, " Daño: ", SHOCKWAVE_DAMAGE)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy):
			continue
		if global_position.distance_to(enemy.global_position) <= SHOCKWAVE_RADIUS:
			var health = enemy.get_node_or_null("HealthComponent")
			if health and health.has_method("take_damage"):
				health.take_damage(SHOCKWAVE_DAMAGE)


func _apply_speed_boost(player: Node2D) -> void:
	if player.has_method("activate_continuous_effect"):
		player.activate_continuous_effect("speed_boost", SPEED_BOOST_DURATION)
		print("[Altar] Boost de velocidad activado! Duración: ", SPEED_BOOST_DURATION, "s")


# --- VFX: Luz de color pulsante ---

func _create_glow_light() -> void:
	# Crear textura radial en degradado blanco → transparente para la luz
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1, 1, 1, 0))

	var tex        := GradientTexture2D.new()
	tex.gradient   = gradient
	tex.fill       = GradientTexture2D.FILL_RADIAL
	tex.fill_from  = Vector2(0.5, 0.5)
	tex.fill_to    = Vector2(1.0, 0.5)
	tex.width      = 256
	tex.height     = 256

	var light            := PointLight2D.new()
	light.name           = "GlowLight"
	light.texture        = tex
	light.color          = altar_color
	light.energy         = 2.5
	light.texture_scale  = 0.9   # Área más pequeña, concentrada alrededor del sprite
	light.blend_mode     = Light2D.BLEND_MODE_ADD
	add_child(light)
	_glow_light = light

	# Pulso fuerte y visible
	_pulse_tween = create_tween().set_loops()
	_pulse_tween.tween_property(light, "energy", 1.8, 1.0).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_pulse_tween.tween_property(light, "energy", 3.5, 1.0).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
