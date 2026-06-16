# speed_boost_altar.gd
extends "res://scenes/altar/altar.gd"

func _ready() -> void:
	altar_type  = AltarType.SPEED_BOOST
	zone_color  = Color(0.3, 1, 0.3, 0.15)
	label_text  = "ALTAR DE VIENTO"
	altar_color = Color(0.3, 1, 0.3)
	super._ready()
