class_name Unit
extends Node2D
@export var projectile_scene: PackedScene
@export var muzzle_flash_scene: PackedScene

const MOVE_MODE_APPEND = "append"
const MOVE_MODE_REPLACE = "replace"
const SOUND_EFFECT_COOLDOWN_MS = 2000

var _engine
var _interface_game
var _map
var _root

var auto_gathering = false
var blocked_by = []
var blocked_maneuver
var blocked_since = null
var build_target = null
var task = null
var sight = []
var move_log = []

var colour_schemes = {
	"base": Color(0, 0, 0, 1),
	"red": Color(0.5, 0, 0, 1),
	"green": Color(0, 0.5, 0, 1),
	"blue": Color(0, 0, 0.5, 1)
}

var collision_bypassed_until_exit_from = null
var compass_points = [
	{"from": 337.5, "to": 22.5, "midpoint": 0, "animation": "north", "frame": 3},
	{"from": 22.5, "to": 67.5, "midpoint": 45, "animation": "northeast", "frame": 4},
	{"from": 67.5, "to": 112.5, "midpoint": 90, "animation": "east", "frame": 5},
	{"from": 112.5, "to": 157.5, "midpoint": 135, "animation": "southeast", "frame": 6},
	{"from": 157.5, "to": 202.5, "midpoint": 180, "animation": "south", "frame": 7},
	{"from": 202.5, "to": 247.5, "midpoint": 235, "animation": "southwest", "frame": 0},
	{"from": 247.5, "to": 292.5, "midpoint": 270, "animation": "west", "frame": 1},
	{"from": 292.5, "to": 337.5, "midpoint": 315, "animation": "northwest", "frame": 2},
]

var construction_progress = 100
var assisters = []
var assistings = []
var progress := 0.0
var gather_cooldown = 1000
var gather_amount := 200.0
var health := 100.0
var is_dead := false
var is_moving := false
var is_rotating := false
var last_attack_time = {}
var movement_destinations = []
var movement_navigation_points = []
var movement_avoidence_point = null
var player = 1
var production_queue = []
var ref = "0x00000"
var related_template = null
var selected := false
var sound_effects = {
	"selected": [],
	"affirmative": [],
	"arrived": [],
	"move": [],
	"died": [],
}
var sound_effects_last = {}
var spawned_at = 0
var stats := {
	"name": "Medium Tank",
	"shortname": "tank_medium",
	"spriteframe": null,
	"spriteframe_animated": "res://units/tank_medium/tank_medium.tres",
	"icon": "res://units/tank_medium/icon.png",
	"types": ["combat", "mobile"], # combat, builder, mobile, immobile, production, structure
	"size": 200,
	"movement_speed": 140,
	"movement_turn_rate": 5,
	"health": 600,
	"weapons": [
		{"name": "mg", "arc": 360, "volly": 9, "reload": 4, "damage": 20, "range": 400, "speed": 1000, "type": "hull", "effect": "mg", "sound":"res://sounds/weapons/mg-light.mp3"}
	],
	"sounds_selected": ["res://sounds/voice/yup1.wav", "res://sounds/voice/yup2.wav"],
	"sounds_affirmative": ["res://sounds/voice/agree1.wav", "res://sounds/voice/agree2.wav", "res://sounds/voice/agree3.wav"],
	"sounds_move": ["res://sounds/other/tracks.mp3"],
	"sounds_arrived": [],
	"sounds_died": ["res://sounds/other/explode.wav"],
	"production_cost": 800,
	"production_time": 10,
	"carry_types": ["oil"],
	"carry_max": 600
}
var statuses := []
var target_current = null
var target_oppertunity = null
var turret_rotation_speed = 3
var velocity := Vector2.ZERO
var carrying = {"oil": {"amount": 0, "maximum": 0, "acted_at": 0}}
var rally_point = null
var meta_data = {}
@onready var progress_bar_stylebox_theme = load("res://effects/progress_bar_resources.tres")
var debug_motion = Vector2.ZERO
var last_obstacle_distance = {}
var sequential_collions = 0
var steering_interest = []
var steering_danger = []
var steering_ray_directions = []
var steering_look_ahead = 100
var steering_num_rays = 16
var steering_debuggers = {}
var left_offset := 0.0
var left_offset_increasing = true


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	add_to_group("entities_unit")
	_root = get_tree().get_nodes_in_group("nodes_root")[0]
	_engine = get_tree().get_nodes_in_group("nodes_engine")[0]
	_map = get_tree().get_nodes_in_group("nodes_map")[0]
	_interface_game = get_tree().get_nodes_in_group("nodes_interface_game")[0]
	# All 32 bits set (default cull mask)
	var mask = 0xFFFFFFFF
	# Clear bit 10 (i.e., hide canvas layer 10)
	mask &= ~(1 << 9)
	# Apply the mask to the default viewport
	get_viewport().canvas_cull_mask = mask
	
	compass_points = _engine.compass_points
	compass_points.sort_custom(func(a,b): return a.to < b.to)
	spawned_at = Time.get_ticks_msec()

	initiate_body()
	initiate_soundsystem()
	initiate_stats()
	initiate_steering()
	update_hud()
	show()
	

	

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	calculate_statuses()
	update_hud(delta)
	if target_current != null and (not is_instance_valid(target_current) or target_current.is_dead == true):
		target_current = null
	
	if target_oppertunity != null and (not is_instance_valid(target_oppertunity) or target_oppertunity.is_dead == true):
		target_oppertunity = null	
	
	work_build_queue(delta)

	no_orders(delta)
	autopilot(delta)
	
func _physics_process(delta: float) -> void:
	
	if is_dead == false:
		if stats.types.has("mobile"):
			if movement_navigation_points.size() > 0:
				set_interest()
				set_danger_v2()	
				move_v2(delta)
			else:
				if movement_destinations.size() > 0:
					$NavAgent.target_position = movement_destinations.front()
					$NavAgent.get_next_path_position()
				else:
					is_moving = false	
				
		
		if stats.weapons.filter(func(w): return w.type == "turret").size() > 0:
			align_turret(delta)
			sync_turret(delta)
			
		make_particles(delta)
		
		if stats.weapons.size() > 0:
			var attack_possible = attempt_attack(delta)
			if attack_possible == false:
				attempt_attack_driveby(delta)
		
		if sight.size() > 0:
			sight.sort_custom(func(a, b): return global_position.distance_to(a.global_position) < global_position.distance_to(b.global_position))
			target_oppertunity = sight[0]
		

func initiate_body():
	var texture_size
	if stats.spriteframe_animated == null:		
		$StructureSprite.texture = stats.spriteframe.duplicate()
		texture_size = $StructureSprite.texture.get_size()
		$StructureSprite.show()
		$StructureShadowSprite.texture = stats.spriteframe.duplicate()
		#$StructureShadowSprite.show()
		$BodySprite.hide()
		$ShadowSprite.hide()
		
		if is_complete() != true:
			$StructureShadowSprite.hide()		
	else:
		var first_animation_name = $BodySprite.sprite_frames.get_animation_names()[0]
		texture_size = $BodySprite.sprite_frames.get_frame_texture(first_animation_name, 0).get_size()
		$BodySprite.sprite_frames = stats.spriteframe_animated.duplicate()
		$ShadowSprite.sprite_frames = stats.spriteframe_animated.duplicate()
		$StructureSprite.hide()
		$StructureShadowSprite.hide()
		$BodySprite.show()
		#$ShadowSprite.show()
		
		if is_complete() != true:
			$ShadowSprite.hide()
		
		if stats.types.has("structure"):
			$BodySprite.play("idle")
			$ShadowSprite.play("idle")
			
		if is_complete() == false:
			$BodySprite.stop()
			$ShadowSprite.stop()
		
	var dimension_scale = texture_size.x / texture_size.y
	var requested_size = Vector2(stats.size, stats.size / dimension_scale)
	$StructureSprite.scale = requested_size / texture_size 
	$StructureShadowSprite.scale = requested_size / texture_size
	$Body/Shape.shape.radius = max(requested_size.x, requested_size.y) / 4
	$Detector/Shape.shape.radius = max(requested_size.x, requested_size.y) / 4
	
	$BodySprite.scale = requested_size / texture_size
	$ShadowSprite.scale = requested_size / texture_size
	
	$HudNode/SelectedSprite.scale = requested_size / $HudNode/SelectedSprite.texture.get_size().x
	
		# Buildings work different than units
	if stats.types.has("structure"):
		$BodyCollision/CollisionShape2D.shape = load("res://effects/isometric_shape_2d.tres")		
		$BodyCollision/CollisionShape2D.scale = Vector2(requested_size.x / 128, requested_size.x / 128)
		var collision_area_size = $BodyCollision/CollisionShape2D.shape.get_rect().size * Vector2(requested_size.x / 128, requested_size.x / 128)
		var calculated_entity_size = Vector2(stats.size, stats.size / dimension_scale)
		var offest = (collision_area_size.y - calculated_entity_size.y) / 2
		$BodyCollision.position.y -= offest
		$BodySprite.z_index = 6
		$ShadowSprite.z_index = 0
		
		$AssistCollision/CollisionShape2D.shape.radius = max(requested_size.x, requested_size.y) / 2
		
		# Find the tiles under the collision poly and set them to a different tile
		# (that is not passable) and looks like some sort of concrete
		var points = []
		var tilemap = _map.get_node("Terrain")
		for point in $BodyCollision/CollisionShape2D.shape.points:
			point *= $BodyCollision/CollisionShape2D.scale * 1.1
			point -= Vector2(1,1) * $BodyCollision/CollisionShape2D.scale * 1.1
			points.push_back(point)
		points = _engine.subdivide_kite(points, 5)
				
		var tile_swaps = []		
		for tile in points:	
			var modded_tile = tile + $BodyCollision.global_position
			var tile_coords = tilemap.local_to_map(modded_tile)
			tile_swaps.push_back({
				"coords": tile_coords,
				"source_id": tilemap.get_cell_source_id(tile_coords),
				"atlas_cords": tilemap.get_cell_atlas_coords(tile_coords),
			})
			tilemap.set_cell(tile_coords, _map.slab_atlas, _map.slab_atlas_coords)
			var oil_tiles = _map.oil_tiles.filter(func(r): return r.cell == tile_coords)
			if oil_tiles.size() > 0 and stats.shortname == "pumpjack":
				carrying.oil.amount = float(_map.oil_tiles[0].amount)
				carrying.oil.maximum = float(_map.oil_tiles[0].amount)	
		meta_data.set("tile_swaps", tile_swaps)		
				
		# Reduce the size of the collider a touch to help smooth collisions		
		$BodyCollision.scale = Vector2(0.8, 0.8)
	else:	
		var sprite_border_factor = 2 # Our sprites have quite a bit transparent border, so we need to shave some of it off
		$BodyCollision/CollisionShape2D.shape.size = requested_size / sprite_border_factor		
		$AssistCollision/CollisionShape2D.shape.radius = max(requested_size.x, requested_size.y) / 2
		
		# Turret Position
		if stats.has('turret_offset'):
			$TurretRay.position = Vector2(stats.turret_offset.x, stats.turret_offset.y) * $BodySprite.scale
			
	var radar_blip_instance = load("res://effects/radar_blip.tscn").instantiate()
	radar_blip_instance.parent_node = self
	_engine.get_node("MapSubViewport/Minimap").add_child(radar_blip_instance)
	
	var shader_material = ShaderMaterial.new()
	shader_material.shader = load("res://enemy_unit.gdshader")
	
	if player == 1:
		radar_blip_instance.get_node("RadarIcon").modulate = colour_schemes.green
	elif player == 2:		
		radar_blip_instance.get_node("RadarIcon").modulate = colour_schemes.red
		$StructureSprite.material = shader_material
		$StructureSprite.material.set_shader_parameter("tint_color", Color(1,0,0,1))
		$StructureSprite.material.set_shader_parameter("strength", 0.3)
		$BodySprite.material = shader_material
		$BodySprite.material.set_shader_parameter("tint_color", Color(1,0,0,1))
		$BodySprite.material.set_shader_parameter("strength", 0.3)
	elif player == 3:
		radar_blip_instance.get_node("RadarIcon").modulate = colour_schemes.red
		$StructureSprite.material = shader_material
		$StructureSprite.material.set_shader_parameter("tint_color", Color(0,1,0,1))
		$StructureSprite.material.set_shader_parameter("strength", 0.3)
		$BodySprite.material = shader_material
		$BodySprite.material.set_shader_parameter("tint_color", Color(0,1,0,1))
		$BodySprite.material.set_shader_parameter("strength", 0.3)	
	elif player == 4:
		radar_blip_instance.get_node("RadarIcon").modulate = colour_schemes.red
		$StructureSprite.material = shader_material
		$StructureSprite.material.set_shader_parameter("tint_color", Color(0,0,1,1))
		$StructureSprite.material.set_shader_parameter("strength", 0.3)
		$BodySprite.material = shader_material
		$BodySprite.material.set_shader_parameter("tint_color",  Color(0,0,1,1))
		$BodySprite.material.set_shader_parameter("strength", 0.3)				
	
func update_facing():	
	
	# We don't need to do this for structures, as they have a fixed facing
	if stats.types.has("structure"):
		return
	
	var degrees = fposmod(rad_to_deg(rotation), 360)
	var inverted_deg = 360 - degrees
	var deg = fposmod(degrees + 90, 360)	
	var facing_midpoint
	var animation_frame
	$BodySprite.rotation_degrees = inverted_deg
	$ShadowSprite.rotation_degrees = inverted_deg
	if stats.has('turret_offset'):
		var new_turret_position = $TurretRay.position
		var original_position = Vector2(stats.turret_offset.x, stats.turret_offset.y) * $BodySprite.scale
		$TurretRay.position = original_position.rotated(deg_to_rad(inverted_deg))

	for point in compass_points:
		if point.from > point.to:
			if deg >= point.from or deg < point.to:
				animation_frame = "face_"+point.animation
				facing_midpoint = point.midpoint
				break
		else:
			if deg >= point.from and deg < point.to:
				animation_frame = "face_"+point.animation
				facing_midpoint = point.midpoint
				break
	
	var facing_offset
	if facing_midpoint == 0:
		if deg >= 348.75:
			facing_midpoint = 360
		facing_offset = deg - facing_midpoint	
	elif(deg > facing_midpoint):
		facing_offset = deg - facing_midpoint
	else:	
		facing_offset = -abs(deg - facing_midpoint)
	
	# Facing tweak fix
	$BodySprite.rotation_degrees += facing_offset / 2
	$ShadowSprite.rotation_degrees += facing_offset / 2		
		
	if $BodySprite.animation != animation_frame:
		$BodySprite.animation = animation_frame
		
	if $ShadowSprite.animation != animation_frame:
		$ShadowSprite.animation = animation_frame
					
func clear_moves():
	is_moving = false
	movement_navigation_points.clear()
	movement_destinations.clear()

func move_to_build(target):
	build_target = target
	
	if target is Area2D:	
		movement_navigation_points.clear()
		movement_destinations.clear()
		movement_destinations.push_front(_engine.get_closest_corner_on_collision_shape(target, global_position))		
	elif target.is_in_group("entities_unit"):	
		movement_navigation_points.clear()
		movement_destinations.clear()
		movement_destinations.push_front(_engine.get_closest_corner_on_collision_shape(target.get_node("BodyCollision"), global_position))		
	
	# If we have multiple units selected, we only play these sounds if we are the first unit of each type
	var matching_type_units = _engine.units.filter(func(u): return u.player == player and u.selected == true and u.stats.shortname == stats.shortname)	
	if matching_type_units.size() > 0 and matching_type_units[0] == self:
		play_sound("affirmative")
		play_sound("move")	

func move_to_point(point, mode):
	build_target = null
	var auto_gathering = false
	var collider = _engine.is_point_inside_area(point, "BodyCollision")
	if collider != null:
		point = _engine.get_closest_corner_on_collision_shape(collider, global_position)
		
	if related_template != null:
		remove_child(related_template)
		related_template.queue_free()
	
	if stats.types.has("immobile") and stats.types.has("production"):
		rally_point = point
	else:
		if mode == MOVE_MODE_APPEND:
			movement_destinations.push_back(point)
		elif mode == MOVE_MODE_REPLACE:
			movement_navigation_points.clear()
			movement_destinations.clear()
			movement_destinations.push_front(point)
			movement_avoidence_point = null
		
		# If we have multiple units selected, we only play these sounds if we are the first unit of each type
		var matching_type_units = _engine.units.filter(func(u): return u.player == player and u.selected == true and u.stats.shortname == stats.shortname)	
		if matching_type_units.size() > 0 and matching_type_units[0] == self:
			play_sound("affirmative")
			play_sound("move")
			
func move_unit(delta: float):	
	var target_position = null	
	if movement_avoidence_point != null:
		target_position = movement_avoidence_point 
		is_moving = true
	elif movement_navigation_points.size() == 0 and movement_destinations.size() > 0:
		#print("No Nav, Has Path")
		$NavAgent.target_position = movement_destinations[0]
		$NavAgent.get_next_path_position()
		is_rotating = false
		return
	elif movement_navigation_points.size() == 0 and movement_destinations.size() == 0:
		is_moving = false
		is_rotating = false
		return
	elif movement_navigation_points.size() > 0:		
		is_moving = true
		target_position = movement_navigation_points[0]
		$NavAgent.get_next_path_position()

	if not is_facing_position(self, target_position, 45):
		is_rotating = true
		rotate_towards_position(target_position, stats.movement_turn_rate * delta)
	else:
		is_rotating = false
		if blocked_by.size() > 0:
			return false
		var to_target = target_position - global_position
		var desired_angle = to_target.angle()	
		var angle_diff = wrapf(desired_angle - rotation, -PI, PI)
		var max_turn = stats.movement_turn_rate * delta
		rotation += clamp(angle_diff, -max_turn, max_turn)
		var move_dir = Vector2.RIGHT.rotated(rotation)
		velocity = move_dir * stats.movement_speed	
		$NavAgent.set_velocity(velocity)
		global_position += velocity * delta
		update_facing()
		if movement_avoidence_point != null:
			if global_position.distance_to(movement_avoidence_point) < 20:
				movement_avoidence_point = null
				if movement_navigation_points.size() > 0:
					$NavAgent.target_position = movement_destinations[0]
					$NavAgent.get_next_path_position()
		
	return true	
		
func rotate_towards_target(target: Node2D, max_step: float) -> void:
	var to_target = (target.global_position - global_position).normalized()
	var target_angle = to_target.angle()
	var angle_diff = wrapf(target_angle - rotation, -PI, PI)
		
	rotation += clamp(angle_diff, -max_step, max_step)
	update_facing()
		
func sync_turret(delta):
	var turret_facing = rad_to_deg($TurretRay.global_rotation)
	var actual_turret_facing = fposmod(turret_facing + 90, 360)
	var animation_frame
	
	for point in compass_points:
		if point.from > point.to:
			if actual_turret_facing >= point.from or actual_turret_facing < point.to:
				animation_frame = point.frame
				break
		else:
			if actual_turret_facing >= point.from and actual_turret_facing < point.to:
				animation_frame = point.frame
				break
	
	$BodySprite.frame = animation_frame
	$ShadowSprite.frame = animation_frame
	
func make_particles(delta):
	if is_moving and blocked_by.size() == 0:
		var t = Engine.get_physics_frames() / 10
		$BodySprite.position.y = sin(t) * 1.5
		$ShadowSprite.position.y = sin(t) * 1.5
		$DustParticles.emitting = velocity.length() > 0.1
	else:
		$BodySprite.position.y = 0
		$DustParticles.emitting = false
		
func calculate_statuses():
	if stats.types.has("builder"):
		if assistings.filter(func(u): return u.player == player and u.is_complete() == false).size() > 0:
			if not statuses.has("building"):
				statuses.push_back("building")
		else:
			if statuses.has("building"):
				statuses.erase("building")		
		
func update_hud(delta = 0):
	$SightCollision.rotation_degrees = 360 - rotation_degrees
	$HudNode.rotation_degrees = 360 - rotation_degrees
	$HudNode/Control/HBoxContainer/VBoxContainer/Health.value = health / stats.health * 100
	if construction_progress >= 0 and construction_progress < 100:
		$HudNode/Control/HBoxContainer/VBoxContainer/Progress.show()
		$HudNode/Control/HBoxContainer/VBoxContainer/Progress.value = construction_progress
	else:
		if production_queue.size() > 0:
			$HudNode/Control/HBoxContainer/VBoxContainer/Progress.show()
			$HudNode/Control/HBoxContainer/VBoxContainer/Progress.value = production_queue[0].progress / production_queue[0].total * 100
		else:
			if carrying.has("oil") and carrying.oil.amount > 0 and carrying.oil.maximum > 0:
				if $HudNode/Control/HBoxContainer/VBoxContainer/Progress.get_theme_stylebox("fill") != progress_bar_stylebox_theme:
					$HudNode/Control/HBoxContainer/VBoxContainer/Progress.add_theme_stylebox_override("fill", progress_bar_stylebox_theme)
					$HudNode/Control/HBoxContainer/VBoxContainer/Progress.show_percentage = true
				$HudNode/Control/HBoxContainer/VBoxContainer/Progress.show()
				$HudNode/Control/HBoxContainer/VBoxContainer/Progress.value = float((carrying.oil.amount / carrying.oil.maximum) * 100)
			else:	
				$HudNode/Control/HBoxContainer/VBoxContainer/Progress.hide()		
			
		
	if selected and statuses.size() > 0:
		$HudNode/Control/HBoxContainer/Indicator.show()
	else:
		$HudNode/Control/HBoxContainer/Indicator.hide()
		
	if selected:
		$HudNode/SelectedSprite.show()
	else:
		$HudNode/SelectedSprite.hide()
		
	if health < stats.health or selected:
		$HudNode/Control/HBoxContainer/VBoxContainer/Health.show()
	else:
		$HudNode/Control/HBoxContainer/VBoxContainer/Health.hide()	
		
func align_turret(delta):
	var desired_angle
	if target_current != null:
		var to_target = target_current.global_position - $TurretRay.global_position
		desired_angle = to_target.angle()
	elif target_oppertunity != null:	
		var to_target = target_oppertunity.global_position - $TurretRay.global_position
		desired_angle = to_target.angle()		
	else:
		desired_angle = rotation
	
	var current_angle = $TurretRay.global_rotation
	var angle_diff = wrapf(desired_angle - current_angle, -PI, PI)

	var max_turn = turret_rotation_speed * delta
	$TurretRay.global_rotation += clamp(angle_diff, -max_turn, max_turn)
	
func attempt_attack(delta):
		
	var could_attack = false
	
	if target_current == null:
		return could_attack
	
	var weapons_out_of_range = []
	var weapons_out_of_arc = []
	for weapon in stats.weapons:		
		if not last_attack_time.has(weapon.name):
			last_attack_time[weapon.name] = 0		
		var distance = get_distance_to_target(self, target_current, true)
		if distance <= weapon.range:
			if weapon.type == "turret":
				if is_facing_target($TurretRay, target_current):
					conduct_fireplan(weapon, target_current)
					could_attack = true
			else:
				if is_facing_target(self, target_current, weapon.arc / 2):
					conduct_fireplan(weapon, target_current)
					could_attack = true
				else:
					weapons_out_of_arc.push_back(weapon)			
		else:
			weapons_out_of_range.push_back(weapon)
			
	
	if weapons_out_of_range.size() > 0 and movement_destinations.size() == 0:
		weapons_out_of_range.sort_custom(func (w): return w.range < w.range)
		var weapon = weapons_out_of_range[0]
		
		# Old Code - No Isometric Scaling
		#var engagement_direction = (target_current.global_position - global_position).normalized()
		#var engagement_position = target_current.global_position - engagement_direction * weapon.range
		
		# New Code - Isometric Scaling
		var offset = target_current.global_position - global_position
		offset.y *= _engine.y_scale 
		var engagement_direction = offset.normalized()
		engagement_direction.y /= _engine.y_scale
		var engagement_position = target_current.global_position - engagement_direction * (weapon.range - ($NavAgent.target_desired_distance * _engine.y_scale))
		movement_destinations.push_back(engagement_position)
		
	if weapons_out_of_arc.size() > 0 and movement_destinations.size() == 0:
		rotate_towards_target(target_current, stats.movement_turn_rate * delta)
		
	return could_attack	
	
func attempt_attack_driveby(delta):
	var could_attack = false

	if target_oppertunity == null:
		return could_attack

	for weapon in stats.weapons:		
		if not last_attack_time.has(weapon.name):
			last_attack_time[weapon.name] = 0		
		var distance = get_distance_to_target(self, target_oppertunity, true)
		if distance <= weapon.range:
			if weapon.type == "turret":
				if is_facing_target($TurretRay, target_oppertunity):
					conduct_fireplan(weapon, target_oppertunity)
					could_attack = true
			else:
				if is_facing_target(self, target_oppertunity, weapon.arc / 2):
					conduct_fireplan(weapon, target_oppertunity)
					could_attack = true
			
	return could_attack
	
func conduct_fireplan(weapon, target):
	if Time.get_ticks_msec() / 1000.0 - last_attack_time[weapon.name] >= weapon.reload:
		last_attack_time[weapon.name] = Time.get_ticks_msec() / 1000.0
		get_node("SoundWeapon_"+weapon.name).pitch_scale = randf_range(0.95, 1.05)
		get_node("SoundWeapon_"+weapon.name).play()
		for i in weapon.volly:
			var projectile = projectile_scene.instantiate()
			get_tree().current_scene.add_child(projectile)
			var volly_delay = 0.1
			if weapon.has("volly_delay"):
				volly_delay = weapon.volly_delay
						
			if is_instance_valid(target):					
				projectile.shooter = self
				projectile.effect = weapon.effect
				projectile.speed = weapon.speed
				projectile.damage = weapon.damage / weapon.volly
				var shot_origin = global_position
				if weapon.type == "turret":
					shot_origin = $TurretRay.global_position + $TurretRay.target_position.rotated($TurretRay.global_rotation)
					if  weapon.effect == "cannon":
						var muzzle_flash = muzzle_flash_scene.instantiate()
						_map.add_child(muzzle_flash)
						muzzle_flash.fire(shot_origin)					
				projectile.fire(shot_origin, target.global_position)
				await get_tree().create_timer(volly_delay).timeout		
	
func no_orders(delta):
	
	if stats.types.has("combat") and movement_destinations.size() == 0 and target_current == null:
		if sight.size() > 0:
			sight.sort_custom(func(a, b): return global_position.distance_to(a.global_position) < global_position.distance_to(b.global_position))
			target_current = sight[0]
	
	# Autoharvest
	if stats.has("carry_max") and movement_destinations.size() == 0 and stats.carry_max > 0:
		auto_gathering = true
		var local_pumpjacks = assistings.filter(func(u): return u.stats.shortname == "pumpjack" and u.carrying.oil.amount > 0 and u.is_complete())
		var local_warehouses = assistings.filter(func(u): return u.stats.shortname == "hq" and u.is_complete())
		if local_pumpjacks.size() > 0 and carrying.oil.amount < stats.carry_max:
			# drink
			gather(local_pumpjacks[0])
		elif local_warehouses.size() > 0 and carrying.oil.amount > 0: 	
			# pour
			deliver(local_warehouses[0])
		elif carrying.oil.amount <= stats.carry_max / 2:
			# go to drink
			var friendly_pumpjacks = _engine.units.filter(func(u): return u.player == player and u.stats.shortname == "pumpjack" and u.carrying.oil.amount > 0 and u.is_complete())
			if friendly_pumpjacks.size() > 0:
				friendly_pumpjacks.sort_custom(func(a, b): return a.global_position.distance_to(global_position) < b.global_position.distance_to(global_position))
				move_to_point(friendly_pumpjacks[0].global_position, MOVE_MODE_REPLACE)
		elif carrying.oil.amount > stats.carry_max / 2:
			# go to pour
			var friendly_warehouses = _engine.units.filter(func(u): return u.player == player and u.stats.shortname == "hq" and u.is_complete())
			if friendly_warehouses.size() > 0:
				friendly_warehouses.sort_custom(func(a, b): return a.global_position.distance_to(global_position) < b.global_position.distance_to(global_position))
				move_to_point(friendly_warehouses[0].global_position, MOVE_MODE_REPLACE)

func autopilot(delta):
	if auto_gathering == true and movement_destinations.size() > 0:
		var local_pumpjacks = assistings.filter(func(u): return u.stats.shortname == "pumpjack" and u.carrying.oil.amount > 0 and u.is_complete())
		var local_warehouses = assistings.filter(func(u): return u.stats.shortname == "hq" and u.is_complete())
		if local_pumpjacks.size() > 0 and carrying.oil.amount < stats.carry_max:
			# Stop here to drink
			movement_destinations.clear()
		elif local_warehouses.size() > 0 and carrying.oil.amount > 0: 	
			# Stop here to pour
			movement_destinations.clear()

func gather(target):
	if carrying.oil.acted_at < Time.get_ticks_msec() - gather_cooldown:
		carrying.oil.acted_at = Time.get_ticks_msec()
		var drink_request = min(target.carrying.oil.amount, (stats.carry_max - carrying.oil.amount), gather_amount)
		target.carrying.oil.amount -= drink_request
		carrying.oil.amount += drink_request
	
func deliver(target):
	if carrying.oil.acted_at < Time.get_ticks_msec() - gather_cooldown:		
		carrying.oil.acted_at = Time.get_ticks_msec()
		var pour_request = min(carrying.oil.amount, gather_amount)
		target.carrying.oil.amount += pour_request
		carrying.oil.amount -= pour_request	
				
func get_distance_to_target(unit: Node2D, target: Node2D, apply_isometric_scaling = false) -> float:
	#var center_distance = unit.global_position.distance_to(target.global_position)
	#var unit_radius = get_unit_radius(unit)
	#var target_radius = get_unit_radius(target)
	#var edge_to_edge_distance = center_distance - (unit_radius + target_radius)
	#return max(edge_to_edge_distance, 0.0)
	var delta = target.global_position - unit.global_position
	#print("Distance: ", delta.length())
	delta.y *= _engine.y_scale
	#print("Corrected Distance: ", delta.length())
	return delta.length()
	
func get_unit_radius(unit: Node2D) -> float:
	var shape = unit.get_node("BodyCollision/CollisionShape2D").shape
	if shape is CircleShape2D:
		return shape.radius
	elif shape is RectangleShape2D:
		return shape.extents.length()
	else:
		return 0.0  # Fallback if unknown shape		
		
func is_facing_target(entity, target: Node2D, tolerance_degrees: float = 5.0) -> bool:
	var to_target = (target.global_position - entity.global_position).normalized()
	var forward = Vector2.RIGHT.rotated(entity.global_rotation)
	var angle_diff = rad_to_deg(forward.angle_to(to_target))
	return abs(angle_diff) <= tolerance_degrees
	
func is_facing_position(entity, pos: Vector2, tolerance_degrees: float = 5.0) -> bool:
	var to_target = (pos - entity.global_position).normalized()
	var forward = Vector2.RIGHT.rotated(entity.global_rotation)
	var angle_diff = rad_to_deg(forward.angle_to(to_target))
	return abs(angle_diff) <= tolerance_degrees			
	
func rotate_towards_position(pos: Vector2, max_step: float) -> void:
	var to_target = (pos - global_position).normalized()
	var target_angle = to_target.angle()
	var angle_diff = wrapf(target_angle - rotation, -PI, PI)
		
	rotation += clamp(angle_diff, -max_step, max_step)
	update_facing()	
	
func initiate_stats():
	health = stats.health
	
func initiate_soundsystem():
	for weapon in stats.weapons:
		var weapon_audio = AudioStreamPlayer2D.new()
		weapon_audio.name = "SoundWeapon_"+weapon.name
		weapon_audio.volume_db = -10
		weapon_audio.stream = weapon.sound
		add_child(weapon_audio)
		
	for soundres in stats.sounds_selected:
		sound_effects["selected"].push_back(soundres)
		
	for soundres in stats.sounds_affirmative:
		sound_effects["affirmative"].push_back(soundres)
		
	for soundres in stats.sounds_arrived:
		sound_effects["arrived"].push_back(soundres)

	for soundres in stats.sounds_move:
		sound_effects["move"].push_back(soundres)

	for soundres in stats.sounds_died:
		sound_effects["died"].push_back(soundres)
		
func play_sound(type):
	if (sound_effects.has(type) and sound_effects[type].size() > 0) or type.begins_with("global_"):
		if not sound_effects_last.has(type):
			sound_effects_last.set(type, 0)
		
		if sound_effects_last[type] < Time.get_ticks_msec() - SOUND_EFFECT_COOLDOWN_MS:
			sound_effects_last[type] = Time.get_ticks_msec()
			if type == "move":
				$SoundEffectMechanical.stream = sound_effects[type].pick_random()
				$SoundEffectMechanical.play()
			elif type.begins_with("global_"):
				if _engine.global_sounds.has(type.substr(7)):
					$SoundEffectMechanical.stream = _engine.global_sounds[type.substr(7)]
					$SoundEffectMechanical.play()
			else:
				$SoundEffectVoice.stream = sound_effects[type].pick_random()
				$SoundEffectVoice.play()


func _on_nav_agent_path_changed() -> void:	
	if $NavAgent.debug_enabled == true:
		print("Nav Agent Path Change", $NavAgent.get_current_navigation_path())
	movement_navigation_points = Array($NavAgent.get_current_navigation_path())

func _on_nav_agent_waypoint_reached(details: Dictionary) -> void:
	if $NavAgent.debug_enabled == true:
		print("Nav Agent Waypoint Reached")	
	if movement_navigation_points.has(details.position):
		var apos = movement_navigation_points.find(details.position)
		movement_navigation_points.pop_at(apos)

func _on_nav_agent_target_reached() -> void:
	if $NavAgent.debug_enabled == true:
		print("Nav Agent Target Reached")
	movement_navigation_points.clear()
	movement_destinations.pop_at(movement_destinations.find($NavAgent.target_position))
	is_moving = false

func _on_nav_agent_navigation_finished() -> void:
	if $NavAgent.debug_enabled == true:
		print("Nav Agent Target Finished")
	movement_navigation_points.clear()
	movement_destinations.pop_at(movement_destinations.find($NavAgent.target_position))
	is_moving = false
				
func take_damage(damage, unit_responsible):
	health -= damage	
	if health <= 0:
		death()
	else:
		# return fire!
		if stats.weapons.size() > 0 and target_current == null and unit_responsible.player != player and is_moving == false:
			target_current = unit_responsible
			
func death():
	_engine.unit_deaths.push_back(Time.get_ticks_msec())
	target_current = null
	is_dead = true
	movement_destinations.clear()
	movement_navigation_points.clear()
	if self in _engine.units:
		_engine.units.erase(self)
		
	var explosion = preload("res://effects/explosion.tscn").instantiate()
	add_child(explosion)		
	$HudNode.hide()
	$StructureSprite.material = null
	$BodySprite.material = null
	$StructureSprite.modulate = Color(0.2, 0.2, 0.2, 1)
	$BodySprite.modulate = Color(0.2, 0.2, 0.2, 1)
	$BodySprite.scale.y = $BodySprite.scale.y / 1.1
	$BodySprite.rotation_degrees += 2
	$StructureShadowSprite.hide()
	$ShadowSprite.hide()
	play_sound("died")
	
	# Flip any swapped tiles back
	if meta_data.has("tile_swaps"):
		var tilemap = _map.get_node("Terrain")
		for tile_swap in meta_data.tile_swaps:
			if tile_swap.has_all(["coords", "source_id", "atlas_coords"]):
				tilemap.set_cell(tile_swap.coords, tile_swap.source_id, tile_swap.atlas_coords)
	
	# Create a tween
	var tween = create_tween()
	tween.tween_property($StructureSprite, "modulate:a", 0.0, 1.0)
	tween.tween_property($BodySprite, "modulate:a", 0.0, 1.0)
	await tween.finished
	queue_free()
	
func get_center_position(offset_x = 0, offset_y = 0):
	var pos_x = global_position.x;
	var pos_y = global_position.y;
	pos_x -= offset_x
	pos_y -= offset_y
	return Vector2(pos_x, pos_y)	

func is_builder():
	if stats.types.has("builder") or stats.types.has("production"):
		if stats.has("production_options") and stats.production_options is Array and stats.production_options.size() > 0:
			return true
	return false
	
func work_build_queue(delta):
	if production_queue.size() > 0:
		production_queue[0].progress += delta
		if is_instance_valid(production_queue[0].button):
			production_queue[0].button.progress = production_queue[0].progress / production_queue[0].total * 100
		
		if production_queue[0].progress >= production_queue[0].total:			
			if is_instance_valid(production_queue[0].button):
				production_queue[0].button.queue_subtract(1)
			work_build_complete(production_queue[0].shortname)
			production_queue.remove_at(0)	
			
func work_build_complete(shortname):
	if player == _engine.PLAYER:		
		_engine.play_sound("complete")
	var new_unit = _engine.spawn_unit(player, global_position, shortname, 270)
	if rally_point == null:
		rally_point = global_position + Vector2(0, -200)
	new_unit.collision_bypassed_until_exit_from = self
	new_unit.movement_destinations.push_front(rally_point)			
	
func build_queue_item_add(shortname, related_button = null):
	if _engine.globals_get(player, "money") != null and _engine.get_unit_stats(shortname).production_cost <= _engine.globals_get(player, "money"):
		_engine.transactions.push_back({"player": player, "type": "withdrawal", "value": _engine.get_unit_stats(shortname).production_cost})
		
		if is_instance_valid(related_button):
			related_button.queue_add(1)
		else:
			related_button = null
				
		production_queue.push_back({
			"shortname": shortname,
			"progress": 0,
			"total": _engine.get_unit_stats(shortname).production_time,
			"button": related_button
		})
	else:
		if player == _engine.PLAYER:
			_interface_game.post_message(_interface_game.craft_message("NOT_ENOUGH_FUNDS", "error"))
	
func build_queue_item_remove(shortname):
	var last_key = null
	var i = 0
	var related_button = null
	for item in production_queue:			
		if item.shortname == shortname:
			last_key = i
			related_button = item.button
		i += 1	
	if last_key != null:
		if is_instance_valid(related_button):
			related_button.queue_subtract(1)
			if last_key == 0:
				related_button.progress = null
		production_queue.remove_at(last_key)
		_engine.transactions.push_back({"player": player, "type": "refund", "value": _engine.get_unit_stats(shortname).production_cost})
		
func is_complete():
	if float(construction_progress) == 100.0:
		return true		
	else:
		return false
		
func construction_completed():
	construction_progress = 100
	$BodySprite.material = null
	$StructureSprite.material = null
	
	#if stats.spriteframe_animated == null:
		#$StructureShadowSprite.show()
	#else:
		#$ShadowSprite.show()	
	
	if stats.types.has("structure") and $BodySprite.visible == true:
		$BodySprite.play("idle")
		$ShadowSprite.play("idle")

func _on_assist_collision_area_entered(area: Area2D) -> void:
	var interloper = area.get_parent()
	if area.name == "AssistCollision":
		if not assistings.has(interloper):
			assistings.push_back(interloper)
			
		if not assisters.has(interloper):
			assisters.push_back(interloper)
			
		if stats.types.has("builder") and build_target == interloper:
			clear_moves()
			
		if stats.types.has("builder") and interloper.construction_progress < 100:
			$BodySprite.play()
			$ShadowSprite.play()

func _on_assist_collision_area_exited(area: Area2D) -> void:
	var interloper = area.get_parent()
	if area.name == "AssistCollision":
		if assistings.has(interloper):
			assistings.erase(interloper)
			
		if assisters.has(interloper):
			assisters.erase(interloper)

func _on_body_sprite_animation_looped() -> void:
	if stats.types.has("builder"):
		if assistings.filter(func(u): return u.player == player and u.is_complete() == false).size() == 0:
			$BodySprite.stop()
			$ShadowSprite.stop()


func _on_sight_collision_area_entered(area: Area2D) -> void:	
	if area.name == "BodyCollision":
		var visible_unit = area.get_parent()
		if player != visible_unit.player:			
			_engine.sight[str(player)].push_back(visible_unit)
			sight.push_back(visible_unit)


func _on_sight_collision_area_exited(area: Area2D) -> void:
	if area.name == "BodyCollision":
		var visible_unit = area.get_parent()
		if player != visible_unit.player:	
			_engine.sight[str(player)].erase(visible_unit)
			sight.erase(visible_unit)

func stuck_detector():
	# dosn't work
	
	# If we're tagged as moving but our destination has remained unchanged, and our current position has remained unchanged
	# we must be stuck, so we'll instead move back to base
	if is_moving == true:
		if move_log.size() >= 2:
			if move_log[0] == move_log[1]:
				var hqs = _engine.units.filter(func(u): return u.player == player and u.stats.shortname == "hq")
				if hqs.size() > 0:
					move_to_point(hqs[0].global_position, MOVE_MODE_REPLACE)


func _on_move_log_timer_timeout() -> void:
	if movement_destinations.size() > 0:
		move_log.push_back({
			"attempted_position": movement_destinations.front(),
			"current_position": global_position			
		})
	
	# Only keep the last three positions
	if move_log.size() > 3:
		move_log.resize(3)
		
func initiate_steering():
	steering_interest.resize(steering_num_rays)
	steering_danger.resize(steering_num_rays)
	steering_ray_directions.resize(steering_num_rays)
	for i in steering_num_rays:
		var angle = i * 2 * PI / steering_num_rays
		steering_ray_directions[i] = Vector2.RIGHT.rotated(angle)		
		
func set_interest():
	if movement_navigation_points.size() > 0:
		var next_waypoint = movement_navigation_points.front()
		var to_waypoint = (next_waypoint - global_position).normalized()
		var local_to_waypoint = to_waypoint.rotated(-rotation)

		for i in range(steering_num_rays):
			var ray_dir = steering_ray_directions[i]  # Already in local space
			var d = ray_dir.dot(local_to_waypoint)
			steering_interest[i] = max(0, d)
			
func set_danger_v2():
	if movement_navigation_points.size() > 0:
		#Cast rays to find danger directions
		var space_state = get_world_2d().direct_space_state
		var ray_length = steering_look_ahead  # Your raycast distance

		for i in steering_num_rays:
			var to_pos = global_position + steering_ray_directions[i].rotated(rotation) * ray_length

			var query = PhysicsRayQueryParameters2D.new()
			query.collide_with_areas = true
			query.collide_with_bodies = false
			query.exclude = [self]
			query.from = global_position
			query.to = global_position + steering_ray_directions[i].rotated(rotation) * steering_look_ahead
			var result = space_state.intersect_ray(query)
			if result and result.get("collider").name == "BodyCollision":
				var hit_distance = global_position.distance_to(result.position)
				var danger = 1.0 - (hit_distance / ray_length)  # danger: 1.0 = close, 0.0 = far
				
				# If our next navpoint is closer than the danger zone, we dont care about the dangerzone
				var next_nav = movement_navigation_points.front()
				if global_position.distance_to(next_nav) > hit_distance:	
					steering_danger[i] = clamp(danger, 0.0, 1.0)
				else:
					steering_danger[i] = 0.0
			else:
				steering_danger[i] = 0.0		

func choose_direction_v2():
	# Eliminate interest in slots with danger
	for i in steering_num_rays:
		if steering_danger[i] > 0.0:
			steering_interest[i] = clamp(steering_interest[i] - steering_danger[i], 0.0, 1.0)		
	# Choose direction based on remaining interest
	
	# Left offset correction for blocked centers
	#var front_positions = [30,31,0,1,2]
	#var front_collsions = 0
	#for front_pos in front_positions:
		#if steering_danger[front_pos] > 0.2:
			#front_collsions += 1
	#
	#if front_collsions > 3 and left_offset == 0:
		#left_offset = 0.01
		#left_offset_increasing = true
	#
	#if left_offset != 0:
		#if left_offset_increasing == true:
			#left_offset += 0.01
		#else:
			#if front_collsions <= 3:
				#left_offset -= 0.01			
		#
		#if left_offset > 1:
			#left_offset_increasing = false
		#elif left_offset < 0:
			#left_offset = 0	
		#
	#steering_interest[25] = clamp(steering_interest[25]+left_offset, 0, 1)
			
	#for direction in steering_ray_directions:
		#if steering_debuggers.has(direction):
			#var node = steering_debuggers.get(direction)
			#node.get_node("Label").text = "[" +str(steering_ray_directions.find(direction)) + "] "
			#if steering_danger[steering_ray_directions.find(direction)] > 0:
				#node.get_node("Label").text += "[D]" + str(snapped(steering_interest[steering_ray_directions.find(direction)], 0.001))
				#
			#else:
				#node.get_node("Label").text += str(snapped(steering_interest[steering_ray_directions.find(direction)], 0.001))
			##node.get_node("Label").text = str(steering_ray_directions.find(direction))
			#node.rotation = -rotation
			#node.position = direction * steering_look_ahead
			#
		#else:
			#var node = Panel.new()
			#var label = Label.new()
			#node.custom_minimum_size = Vector2(60,22)
			#label.name = "Label"
			#$MoveDebugControl.add_child(node)
			#node.add_child(label)
			#steering_debuggers.set(direction, node)					
			
	var chosen_dir = Vector2.ZERO
	for i in steering_num_rays:
		chosen_dir += steering_ray_directions[i] * steering_interest[i]
	return chosen_dir.normalized()


func move_v2(delta):
	$NavAgent.get_next_path_position()
	var required_direction = choose_direction_v2()
	if required_direction == Vector2.ZERO:
		return
	
	# Step 1: Convert desired direction from local to world space
	var world_direction = required_direction.rotated(rotation)
	
	# Step 2: Compute target angle from current facing
	var target_angle = world_direction.angle()
	
	# Step 3: Smoothly rotate towards target angle
	rotation = lerp_angle(rotation, target_angle, stats.movement_turn_rate * delta)
	update_facing()
	# Step 4: Move in the direction we're now facing
	var facing_vector = Vector2.RIGHT.rotated(rotation)
	var velocity = facing_vector * stats.movement_speed	 * delta
	
	mover_and_slider(velocity)	
	

func mover_and_slider(motion: Vector2):
	var from_pos = global_position
	var to_pos = from_pos + motion
	$Detector.global_position = to_pos
	var overlapping = $Detector.get_overlapping_areas().filter(func(a): return a != $Body and a.name == "Body")
	overlapping.sort_custom(func(a, b): return a.get_parent().global_position.distance_to(self.global_position) < b.get_parent().global_position.distance_to(self.global_position))
	if overlapping.size() == 0:
		global_position = to_pos
		sequential_collions = 0
		is_moving = true
	else: 		
		
		var obstacle = overlapping.front()
		var obstacle_radius = obstacle.get_node("Shape").shape.radius * obstacle.get_parent().scale.x
		var collision_radius = $Body/Shape.shape.radius * scale.x	
		var obstacle_pos = obstacle.get_parent().global_position
		var collision_vector = to_pos - obstacle_pos
		var distance = collision_vector.length()		
		var combined_radius = collision_radius + obstacle_radius
		var after_dist = 0.0
		if not last_obstacle_distance.has(obstacle.get_parent()):
			last_obstacle_distance.set(obstacle.get_parent(), 1000.0)
		var penetration = combined_radius - distance
		
		var angle_diff_deg = Utils.remote_position_relative_angle(global_position, rotation, obstacle.get_parent().global_position)
		# If this is infront of us, register a collision
		if angle_diff_deg < 120 or angle_diff_deg > 240:
			sequential_collions += 1
			if sequential_collions > 100:
				unsticker(sequential_collions)
		
		var normal: Vector2
		if distance == 0:
			# Exactly overlapping centers, pick arbitrary normal
			normal = Vector2(1, 0)
		else:
			normal = collision_vector / distance

		var slide = motion.slide(normal)
		var slide_pos = from_pos + slide
		var dist_after_slide = slide_pos.distance_to(obstacle_pos)
		var dist_after_regular_move = to_pos.distance_to(obstacle_pos)
		#print("Predicted Diff Move: ", last_obstacle_distance.get(obstacle.get_parent()) - dist_after_regular_move, " Predicted Diff Slide: ", last_obstacle_distance.get(obstacle.get_parent()) - dist_after_slide, " Angle:", angle_diff_deg)
		if dist_after_regular_move > last_obstacle_distance.get(obstacle.get_parent()) or (angle_diff_deg > 120 and angle_diff_deg < 240):
			# Regular move takes us away from the target, use that
			pass
		elif dist_after_slide > last_obstacle_distance.get(obstacle.get_parent()) - 0.1: # tiny bit of grace
			# Slide takes us away from the target, use that
			to_pos = slide_pos
			is_moving = true
		else:
			# No criteria met, stay still
			to_pos = global_position
			is_moving = false

		$Detector.global_position = to_pos
		overlapping = $Detector.get_overlapping_areas().filter(
			func(a): 
				return (
					a != $Body 
					and a.name == "Body" 
					and a != obstacle
					#and (
						#Utils.remote_position_relative_angle(global_position, rotation, a.get_parent().global_position) < 90
						#or Utils.remote_position_relative_angle(global_position, rotation, a.get_parent().global_position) > 270
						#)
					)
				)
		if overlapping.size() == 0:
			global_position = to_pos
			last_obstacle_distance.set(obstacle.get_parent(),  to_pos.distance_to(obstacle_pos))
		else:
			last_obstacle_distance.set(obstacle.get_parent(),  global_position.distance_to(obstacle_pos))	
			pass	
				
func unsticker(num_collisions):	
	if movement_navigation_points.size() > 0:
		if num_collisions > 1000:
			print("Stuck for 1500, stopping.")
			movement_navigation_points.clear()
			sequential_collions = 0
		elif num_collisions > 500:	
			if global_position.distance_to(movement_navigation_points.front()) < 400:
				# We're close enough, lets stop
				print("Stuck for 500 and within 400, stopping.")
				movement_navigation_points.clear()
				sequential_collions = 0
		elif num_collisions > 250:		
			if global_position.distance_to(movement_navigation_points.front()) < 200:			
				# We're close enough, lets stop
				print("Stuck for 250 and within 200, stopping.")
				movement_navigation_points.clear()
				sequential_collions = 0
		elif num_collisions > 100:
			if movement_navigation_points.front() == null or global_position.distance_to(movement_navigation_points.front()) < 50 :
				# We're close enough, lets stop
				print("Stuck for 100 and within 50, stopping.")
				movement_navigation_points.clear()
				sequential_collions = 0	
