# hit_particles.gd
extends CPUParticles2D

func _ready() -> void:
	# Asegurarnos de que emite de inmediato
	emitting = true
	
	# Auto-destrucción al terminar la emisión de las partículas
	finished.connect(queue_free)
