# tank_enemy.gd
extends "res://scenes/enemy/enemy.gd"

func _ready() -> void:
	type = EnemyType.TANQUE
	
	# Set default stats for Tank enemy if not overridden in the scene
	if speed == 100.0:
		speed = 55.0
	if damage == 1.0:
		damage = 3.0
	if attack_rate == 0.8:
		attack_rate = 1.2
	if base_max_health == 10.0:
		base_max_health = 35.0
		
	super._ready()
