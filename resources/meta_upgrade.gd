# meta_upgrade.gd
extends Resource
class_name MetaUpgrade

@export var id: String = ""
@export var name: String = ""
@export var description: String = ""
@export var cost: int = 10
@export var icon: Texture2D = null
@export var pos: Vector2 = Vector2.ZERO
@export var prereqs: Array[String] = []
