# generate_upgrades.gd
extends SceneTree

func _init() -> void:
	print("Generando recursos de meta-progresión...")
	var dir = DirAccess.open("res://")
	if not dir.dir_exists("res://resources/upgrades"):
		var err = dir.make_dir_recursive("res://resources/upgrades")
		if err != OK:
			print("Error al crear res://resources/upgrades: ", err)
			quit(1)
			return
		
	var script = load("res://resources/meta_upgrade.gd")
	if not script:
		print("Error: No se pudo cargar res://resources/meta_upgrade.gd")
		quit(1)
		return
	
	var configs = {
		"hp_1": {
			"name": "Vigor Ancestral I",
			"desc": "Aumenta la salud máxima de forma permanente en +5 HP.",
			"cost": 10,
			"pos": Vector2(640, 360),
			"prereqs": []
		},
		"speed_1": {
			"name": "Paso Ligero",
			"desc": "Incrementa la velocidad de movimiento base de forma permanente en +20.",
			"cost": 20,
			"pos": Vector2(640, 240),
			"prereqs": ["hp_1"]
		},
		"hp_2": {
			"name": "Vigor Ancestral II",
			"desc": "Aumenta la salud máxima de forma permanente en +10 HP adicionales.",
			"cost": 45,
			"pos": Vector2(640, 120),
			"prereqs": ["speed_1"]
		},
		"unlock_fire": {
			"name": "Llama Errante",
			"desc": "Desbloquea las cartas de elemento Fuego y Hielo para que aparezcan al subir de nivel.",
			"cost": 25,
			"pos": Vector2(640, 480),
			"prereqs": ["hp_1"]
		},
		"unlock_magnet": {
			"name": "Atracción Mística",
			"desc": "Desbloquea la carta de Imán, que atrae todas las gemas de experiencia en pantalla.",
			"cost": 40,
			"pos": Vector2(800, 480),
			"prereqs": ["unlock_fire"]
		},
		"unlock_shield": {
			"name": "Baluarte Espiritual",
			"desc": "Desbloquea la carta de Escudo Protector y la carta de Bolas de Energía Orbitantes.",
			"cost": 60,
			"pos": Vector2(960, 480),
			"prereqs": ["unlock_magnet"]
		},
		"unlock_fast_enemy": {
			"name": "Rastreadores Rápidos",
			"desc": "Habilita la aparición de enemigos Rápidos (Verdes). Otorgan +1 💎 al derrotarlos.",
			"cost": 15,
			"pos": Vector2(480, 360),
			"prereqs": ["hp_1"]
		},
		"unlock_tank_enemy": {
			"name": "Colosos Acorazados",
			"desc": "Habilita la aparición de enemigos Tanques (Azules). Otorgan +3 💎 al derrotarlos.",
			"cost": 30,
			"pos": Vector2(320, 360),
			"prereqs": ["unlock_fast_enemy"]
		},
		"unlock_lightning_card": {
			"name": "Ira del Cielo",
			"desc": "Desbloquea la carta de Rayo, que electrocuta de forma encadenada a los enemigos cercanos.",
			"cost": 45,
			"pos": Vector2(160, 360),
			"prereqs": ["unlock_tank_enemy"]
		}
	}
	
	var default_icon = load("res://icon.svg")
	
	for id in configs.keys():
		var c = configs[id]
		var upgrade = script.new()
		upgrade.id = id
		upgrade.name = c.name
		upgrade.description = c.desc
		upgrade.cost = c.cost
		upgrade.pos = c.pos
		upgrade.prereqs.assign(c.prereqs)
		upgrade.icon = default_icon
		
		var path = "res://resources/upgrades/" + id + ".tres"
		var err = ResourceSaver.save(upgrade, path)
		if err == OK:
			print("Guardado: ", path)
		else:
			print("Error al guardar ", path, ": ", err)
			
	quit(0)
