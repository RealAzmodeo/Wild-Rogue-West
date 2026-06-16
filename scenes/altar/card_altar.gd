# card_altar.gd
extends "res://scenes/altar/altar.gd"

func _ready() -> void:
	altar_type  = AltarType.CARD
	zone_color  = Color(1, 0.85, 0.2, 0.15)
	label_text  = "ALTAR DE CARTAS"
	altar_color = Color(1, 0.85, 0.2)
	super._ready()
