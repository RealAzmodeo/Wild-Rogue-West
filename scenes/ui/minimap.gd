# minimap.gd
# This script handles a lightweight, custom 2D Canvas-based radar minimap.
# It renders surrounding Points of Interest (POIs) such as Altars and Portals
# relative to the player's position, without relying on costly subviewports.
extends Control

# --- CONFIGURABLE DESIGN CONSTANTS ---
# You can tweak these values directly to adjust the radar visual style and scale.
# Radius of the radar boundary circle in pixels.
var radar_radius: float = 55.0
# Center offset of the radar circle within this Control node.
var center: Vector2 = Vector2(65, 65)
# Maximum distance in game pixels that the radar will scan for POIs.
# Objects further than this distance from the player will not be rendered on the radar.
var max_range: float = 1200.0

# --- INTERNAL STATE VARIABLES ---
# Rotating sweep line angle (in radians) to create a glowing radar animation.
var sweep_angle: float = 0.0
# Reference to the player node. Will be resolved automatically if not set.
var player_ref: Node2D = null

func _ready() -> void:
	# Set a default size for the Control node. Ensure it matches the layout in main.tscn.
	custom_minimum_size = Vector2(130, 130)
	# Make sure the minimap continues updating and drawing even when the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
	# Rotate the radar sweep line needle over time (multiplier controls rotation speed).
	sweep_angle = fmod(sweep_angle + delta * 2.5, 2.0 * PI)
	
	# Dynamically locate the player in the scene tree if the reference is lost/null.
	if not is_instance_valid(player_ref):
		player_ref = get_tree().get_first_node_in_group("player") as Node2D
		
	# Queue a redraw of the CanvasItem, which invokes the _draw() method on the next frame.
	queue_redraw()

func _draw() -> void:
	# 1. DRAW RADAR BACKGROUND
	# Draws a semi-transparent dark circle to serve as the radar monitor backdrop.
	draw_circle(center, radar_radius, Color(0.04, 0.04, 0.06, 0.7))
	
	# 2. DRAW RADAR GRID RINGS
	# Faint concentric guidelines representing distance tiers (33% range, 66% range, and boundary).
	draw_arc(center, radar_radius * 0.33, 0, 2 * PI, 32, Color(1.0, 0.85, 0.2, 0.1), 1.0)
	draw_arc(center, radar_radius * 0.66, 0, 2 * PI, 32, Color(1.0, 0.85, 0.2, 0.1), 1.0)
	draw_arc(center, radar_radius, 0, 2 * PI, 64, Color(1.0, 0.85, 0.2, 0.4), 1.5)
	
	# 3. DRAW ROTATING SWEEP LINE
	# Glowing cyan line sweeping clockwise around the radar center.
	var sweep_vector = Vector2.RIGHT.rotated(sweep_angle) * radar_radius
	draw_line(center, center + sweep_vector, Color(0.0, 0.8, 1.0, 0.45), 1.5)
	
	# If the player is invalid (e.g. game not started or player dead), stop drawing dots.
	if not is_instance_valid(player_ref):
		return
		
	var player_pos = player_ref.global_position
	
	# 4. DRAW ALTARS
	# Scan all nodes placed under the "altars" group.
	var altars = get_tree().get_nodes_in_group("altars")
	for altar in altars:
		if not is_instance_valid(altar):
			continue
			
		var diff = altar.global_position - player_pos
		var dist = diff.length()
		
		# Only render the dot if it falls within our maximum scan range
		if dist <= max_range:
			# Check if the altar is already completed/activated.
			# If so, draw it as a deactivated/spent gray dot.
			var is_activated = altar.get("activated") == true
			var dot_color = Color(0.5, 0.5, 0.5, 0.6) # Default spent/deactivated color
			
			if not is_activated:
				# Categorize the dot color based on the altar's type enum:
				# 0: Experience, 1: Card Selection, 2: Shockwave/Chaos, 3: Speed Boost.
				var altar_type = altar.get("type")
				match altar_type:
					0: # EXPERIENCE
						dot_color = Color(0.0, 0.8, 1.0, 0.95) # Glowing Cyan
					1: # CARD Selection
						dot_color = Color(1.0, 0.85, 0.2, 0.95) # Gold
					2: # SHOCKWAVE / Chaos
						dot_color = Color(1.0, 0.3, 0.3, 0.95) # Bright Red
					3: # SPEED_BOOST / Wind
						dot_color = Color(0.3, 1.0, 0.3, 0.95) # Vibrant Green
			
			# Map the physical 2D offset to the circular radar viewport scale
			var dir = diff.normalized()
			var dot_pos = center + dir * (dist / max_range) * radar_radius
			draw_circle(dot_pos, 2.5, dot_color)
			
	# 5. DRAW PORTALS
	# Scan all nodes placed under the "portals" group.
	var portals = get_tree().get_nodes_in_group("portals")
	for portal in portals:
		if not is_instance_valid(portal):
			continue
			
		var diff = portal.global_position - player_pos
		var dist = diff.length()
		
		if dist <= max_range:
			# Portals have an "is_active" property. Active portals link to the Void.
			var is_active = portal.get("is_active") == true
			var dot_color = Color(0.5, 0.5, 0.5, 0.6) # Closed/Clausurado portal color
			
			if is_active:
				# Active portals blink/pulse dynamically using system time to draw attention.
				var blink = fmod(Time.get_ticks_msec() / 180.0, 2.0) > 1.0
				if blink:
					dot_color = Color(0.9, 0.2, 0.9, 1.0) # Neon Purple
				else:
					dot_color = Color(0.6, 0.0, 0.7, 0.8) # Deep Violet
					
			var dir = diff.normalized()
			var dot_pos = center + dir * (dist / max_range) * radar_radius
			draw_circle(dot_pos, 3.5, dot_color)
			
			# Render an additional radar target ring around active portals
			if is_active:
				draw_arc(dot_pos, 5.0, 0, 2 * PI, 16, Color(0.9, 0.2, 0.9, 0.5), 1.0)
				
	# 6. DRAW PLAYER NODE
	# A bright green dot represents the player's position, fixed at the center of the radar.
	draw_circle(center, 3.0, Color(0.1, 0.9, 0.3, 1.0))
