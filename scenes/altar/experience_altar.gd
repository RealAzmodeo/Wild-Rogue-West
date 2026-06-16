# experience_altar.gd
extends "res://scenes/altar/altar.gd"

func _ready() -> void:
	altar_type  = AltarType.EXPERIENCE
	zone_color  = Color(0, 0.8, 1, 0.15)
	label_text  = "ALTAR DE EXPERIENCIA"
	altar_color = Color(0, 0.8, 1)
	super._ready()
