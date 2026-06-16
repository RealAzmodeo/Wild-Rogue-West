# normal_enemy.gd
extends "res://scenes/enemy/enemy.gd"

func _ready() -> void:
	type = EnemyType.NORMAL
	
	# Set default stats for Normal enemy if not overridden in the scene
	if speed == 100.0:
		speed = 100.0
	if damage == 1.0:
		damage = 1.0
	if attack_rate == 0.8:
		attack_rate = 0.8
	if base_max_health == 10.0:
		base_max_health = 10.0
		
	super._ready()
