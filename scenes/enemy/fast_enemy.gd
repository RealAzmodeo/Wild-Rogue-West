# fast_enemy.gd
extends "res://scenes/enemy/enemy.gd"

func _ready() -> void:
	type = EnemyType.RAPIDO
	
	# Set default stats for Fast enemy if not overridden in the scene
	if speed == 100.0:
		speed = 175.0
	if damage == 1.0:
		damage = 0.5
	if attack_rate == 0.8:
		attack_rate = 0.6
	if base_max_health == 10.0:
		base_max_health = 4.0
		
	super._ready()
