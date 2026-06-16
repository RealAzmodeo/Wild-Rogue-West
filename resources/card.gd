# card.gd
class_name Card
extends Resource

@export var card_name: String = ""
@export var element: String = "Normal" # Fuego, Hielo, Rayo, etc.
@export var damage: float = 2.0
@export var duration: float = 5.0 # Duración en segundos de la carta activa
@export var attack_rate: float = 0.5 # Tiempo entre disparos
@export var projectile_color: Color = Color.WHITE
@export var is_continuous: bool = false
@export var continuous_type: String = "" # magnet, shield, energy_balls
@export var max_shots: int = 0
@export var projectile_scene: PackedScene

