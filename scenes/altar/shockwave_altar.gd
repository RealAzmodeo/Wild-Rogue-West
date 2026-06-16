# shockwave_altar.gd
extends "res://scenes/altar/altar.gd"

func _ready() -> void:
	altar_type  = AltarType.SHOCKWAVE
	zone_color  = Color(1, 0.3, 0.3, 0.15)
	label_text  = "ALTAR DE CAOS"
	altar_color = Color(1, 0.3, 0.3)
	super._ready()
