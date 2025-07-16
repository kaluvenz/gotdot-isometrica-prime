class_name GameEngine
extends Node2D
var game_map
var _root
var _map
var _interface_game
var units = []
const PLAYER = 1
const SOUND_EFFECT_COOLDOWN_MS = 3000
# Drag Selecting
var is_dragging := false
var drag_start = null
var drag_end = null
var compass_points = [
	{"from": 348.75, "to": 11.25,   "midpoint": 0,    "animation": "north", "frame": 12},
	{"from": 191.25, "to": 213.75, "midpoint": 202.5, "animation": "south-southwest", "frame": 7},
	{"from": 213.75, "to": 236.25, "midpoint": 225, "animation": "southwest", "frame": 0},
	{"from": 236.25, "to": 258.75, "midpoint": 247.5, "animation": "west-southwest", "frame": 1},
	{"from": 258.75, "to": 281.25, "midpoint": 270, "animation": "west", "frame": 8},
	{"from": 281.25, "to": 303.75, "midpoint": 292.5, "animation": "west-northwest", "frame": 9},
	{"from": 303.75, "to": 326.25, "midpoint": 315, "animation": "northwest", "frame": 10},
	{"from": 326.25, "to": 348.75, "midpoint": 337.5, "animation": "north-northwest", "frame": 11},	
	{"from": 11.25,  "to": 33.75,  "midpoint": 22.5,  "animation": "north-northeast", "frame": 13},
	{"from": 33.75,  "to": 56.25,  "midpoint": 45,    "animation": "northeast", "frame": 14},
	{"from": 56.25,  "to": 78.75,  "midpoint": 67.5,  "animation": "east-northeast", "frame": 15},
	{"from": 78.75,  "to": 101.25, "midpoint": 90,    "animation": "east", "frame": 2},
	{"from": 101.25, "to": 123.75, "midpoint": 112.5, "animation": "east-southeast", "frame": 3},
	{"from": 123.75, "to": 146.25, "midpoint": 135,   "animation": "southeast", "frame": 4},
	{"from": 146.25, "to": 168.75, "midpoint": 157.5, "animation": "south-southeast", "frame": 5},
	{"from": 168.75, "to": 191.25, "midpoint": 180,   "animation": "south", "frame": 6},
]
var y_scale = 1
var unit_catelogue = {}
var globals = {}
var global_template = {
		"name": "Player",
		"money": 0,
}
var transactions = []
var global_sounds = {
	"base_attack": preload("res://sounds/notifications/base_attack.wav"),
	"building": preload("res://sounds/notifications/building.wav"),
	"built": preload("res://sounds/notifications/built.wav"),
	"complete": preload("res://sounds/notifications/complete.wav"),
	"construction": preload("res://sounds/notifications/construction.wav"),
	"enemy_approaching": preload("res://sounds/notifications/enemy_approaching.wav"),
	"radar_on": preload("res://sounds/notifications/radar_on.wav"),
}
@export var build_shader_material: ShaderMaterial
var sound_effects_last = {}
var _post_ready_run = false
var objectives := []
var started_at = null
var current_map = "greenfingers"
var engine_loaded = false
var sight = {
	"1": [],
	"2": [],
	"3": [],
	"4": [],
}
var unit_deaths = []


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	add_to_group("nodes_engine")
	_root = get_tree().get_nodes_in_group("nodes_root")[0]
	
	#preload_units()
	_root.loading_screen.start()
	var thread := Thread.new()
	thread.start(_threaded_preload_units)

func _threaded_preload_units():
	preload_units()
	# When it's done, call back to main thread to continue
	call_deferred("_on_units_preloaded")
	
func _on_units_preloaded():
	# Hide loading UI
	_root.loading_screen.stop()
	engine_loaded = true
	
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	
	if engine_loaded == true:
		if _post_ready_run == false:
			_post_ready()
			_post_ready_run = true
		
		process_transactions(delta)
		process_construction(delta)
		process_income(delta)
		process_visible_units_for_player()
		process_unit_deaths()
	
func _post_ready():

	_root.fade_tween.kill()
	_root.audio_player.volume_db = _root.last_volume_level
	_root.music_theme = "peace"
	var suitable_track_indexes = _root.pick_suitable_track()	
				
	if suitable_track_indexes.size() > 0:
		_root.play_track(suitable_track_indexes.pick_random())

	game_map = load("res://map.tscn").instantiate()
	game_map.map_name = current_map
	add_child(game_map)

	_root.interface = load("res://interface_game.tscn").instantiate()
	_root.add_child(_root.interface)
	
	var game_map_copy = game_map.get_node("Terrain").duplicate()
	game_map_copy.set_script(null)
	$MapSubViewport/Minimap.add_child(game_map_copy)
	var shroud_layer_copy = game_map.shroud_layer.duplicate()
	shroud_layer_copy.name = "TerrainShroud"
	$MapSubViewport/Minimap.add_child(shroud_layer_copy)
	$MapSubViewport/Minimap/Terrain.modulate = Color(1,1,1,0.9)
	$MapSubViewport/MapCamera.make_current()
	$MapSubViewport/MapCamera.global_position = Vector2(0, 0)	
	$MapSubViewport/MapCamera.zoom = Vector2(0.05, 0.05)
	var tile_size = game_map.get_node("Terrain").tile_set.tile_size
	var used_rect = game_map.get_node("Terrain").get_used_rect()
	var map_size = Vector2(used_rect.size.x * tile_size.x,  used_rect.size.y * tile_size.y)
	$MapSubViewport.size.x = 512
	$MapSubViewport.size.y = 256		
	_map = get_tree().get_nodes_in_group("nodes_map")[0]
	_interface_game = get_tree().get_nodes_in_group("nodes_interface_game")[0]
	_interface_game.post_message(_interface_game.craft_message("WELCOME", "notification"))	
	
func spawn_unit(player, pos: Vector2, shortname = null, rotation_deg = null, construction_progress = 100):

	if not unit_catelogue.has(shortname):
		push_error(shortname, " does not exist")
		return null

	var unit_scene
		
	if shortname.begins_with("squad_"):
		unit_scene = load("res://units/squad/squad.tscn")
	else:
		unit_scene = load("res://unit.tscn")
	
	var unit_instance = unit_scene.instantiate()
	unit_instance.visible = false
	unit_instance.player = player
	unit_instance.global_position = pos
	if rotation_deg != null:
		unit_instance.rotation_degrees = rotation_deg
	unit_instance.stats = get_unit_stats(shortname)
	unit_instance.ref = unit_instance.stats.shortname+"_"+str(Time.get_ticks_usec()).md5_text()
	unit_instance.construction_progress = construction_progress	
	game_map.add_child(unit_instance)
	unit_instance.update_facing()
	units.push_front(unit_instance)
	
	return unit_instance
	
		
func _input(event):
	if engine_loaded == true and is_instance_valid(_root.interface):
		if _root.interface.is_mouse_over_ui() and is_dragging == false:
			return false
		var camera := get_viewport().get_camera_2d()
		var click_pos = camera.get_global_mouse_position()
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_released():
			if is_dragging:
				drag_end = click_pos
				is_dragging = false
			
				$SelectionRect.visible = false
				$SelectionRect.position = Vector2.ZERO
				$SelectionRect.size = Vector2.ZERO
				var top_left := Vector2(
					min(drag_start.x, drag_end.x),
					min(drag_start.y, drag_end.y)
				)

				var size := Vector2(
					abs(drag_end.x - drag_start.x),
					abs(drag_end.y - drag_start.y)
				)

				var rect := Rect2(top_left, size)
				for unit in get_tree().get_nodes_in_group("entities_unit"):
					if rect.has_point(unit.global_position) and unit.player == PLAYER:
						unit.selected = true
				drag_start = null
				drag_end = null		
			else:	
				if drag_start.distance_to(click_pos) < 10:
					drag_start = null
					
				var node = get_node_at_mouse(click_pos)
				if node != null and node.is_in_group("entities_unit"):
					if node.player == PLAYER:
						var builder_units_selected = units.filter(func(u): return u.player == PLAYER and u.selected == true and u.stats.types.has("builder"))
						if node.is_complete() == false and builder_units_selected.size() > 0:
							for builder_unit in builder_units_selected:
								builder_unit.move_to_build(node)
						else:	
							if Input.is_key_pressed(KEY_SHIFT):
								if node.selected == true:
									node.selected = false
								else:
									node.selected = true	
							else:	
								for deselect_unit in units.filter(func(u): return u.selected and u.player == PLAYER):
									deselect_unit.selected = false
								node.selected = true
								node.play_sound("selected")
					else:
						for selected_unit in units.filter(func(u): return u.player == PLAYER and u.selected == true):
							# Attack is simple, clear move orders and then set a new target.
							selected_unit.clear_moves()
							selected_unit.target_current = node
				else: # We did not click a unit
					var selected_units = units.filter(func(u): return u.player == PLAYER and u.selected == true)
					if selected_units.size() > 0:
						if Input.is_key_pressed(KEY_SHIFT):
							move_units(selected_units, click_pos, Unit.MOVE_MODE_APPEND)
						else:
							move_units(selected_units, click_pos, Unit.MOVE_MODE_REPLACE)
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed():
			drag_start = click_pos
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.is_released():
			for deselect_unit in units.filter(func(u): return u.selected and u.player == PLAYER):
				deselect_unit.selected = false
			
		if event is InputEventMouseMotion and drag_start != null:
			if drag_start.distance_to(click_pos) > 10:
				is_dragging = true
				$SelectionRect.visible = true
				drag_end = click_pos
				var rect := Rect2(drag_start, drag_end - drag_start)
				rect = rect.abs()
				$SelectionRect.position = rect.position
				$SelectionRect.size = rect.size
	
		
func get_node_at_mouse(mouse_pos: Vector2):
	var space_state = get_world_2d().direct_space_state
	var query := PhysicsPointQueryParameters2D.new()
	query.position = mouse_pos
	query.collide_with_bodies = true
	query.collide_with_areas = true
	query.collision_mask = 0x00000001

	var result = get_world_2d().direct_space_state.intersect_point(query, 32).filter(func(c): return c.get("collider").name == "BodyCollision")
	if result.size() > 0:
		return result[0].get("collider").get_parent()  # The actual node
	return null	
	
#func move_units(selected_units, point, mode):
#	for mu in selected_units:
#		mu.move_to_point(point, mode)

func move_units(selected_units, point, mode):
	if selected_units.size() == 1:
		selected_units[0].move_to_point(point, mode)
	elif selected_units.size() > 1:	
		var formation_positions = build_formation_grid(point, selected_units)
		var arrival_times = get_arrival_times(selected_units, point)

		var units_with_times = []
		for i in range(selected_units.size()):
			units_with_times.append({
				"unit": selected_units[i],
				"time": arrival_times[i]
			})

		units_with_times.sort_custom(func(a, b): return -1 if a["time"] < b["time"] else (1 if a["time"] > b["time"] else 0))

		for i in range(units_with_times.size()):
			var mu = units_with_times[i]["unit"]
			var target_pos = formation_positions[i]
			mu.move_to_point(target_pos, mode)

func get_unit_size(unit) -> Vector2:
	var collision_shape = unit.get_node("BodyCollision/CollisionShape2D")
	if collision_shape and collision_shape.shape:
		var shape = collision_shape.shape
		if shape is RectangleShape2D:
			return shape.extents * 2  # extents is half-size, so *2 for full size
		elif shape is CircleShape2D:
			var diameter = shape.radius * 2
			return Vector2(diameter, diameter)
		else:
			# Add support for other shapes if needed
			return Vector2(32, 32)  # default fallback size
	return Vector2(32, 32)  # fallback if no collision shape found
	
func get_arrival_times(units: Array, target: Vector2) -> Array:
	var times = []
	for mu in units:
		var dist = mu.global_position.distance_to(target)
		var speed = max(mu.stats.movement_speed, 0.01)  # avoid div by zero
		times.append(dist / speed)
	return times	
	
func build_formation_grid(center: Vector2, units: Array, spacing_margin: float = 4.0) -> Array:
	var unit_count = units.size()
	var grid_size = int(ceil(sqrt(unit_count)))
	
	var col_widths = []
	var row_heights = []
	for i in range(grid_size):
		col_widths.append(0.0)
		row_heights.append(0.0)
	
	# Get sizes dynamically from colliders
	var sizes = []
	for mu in units:
		sizes.append(get_unit_size(mu))
	
	for i in range(unit_count):
		var row = i / grid_size
		var col = i % grid_size
		var size = sizes[i]
		col_widths[col] = max(col_widths[col], size.x + spacing_margin)
		row_heights[row] = max(row_heights[row], size.y + spacing_margin)
	
	var col_offsets = []
	var offset = 0.0
	for w in col_widths:
		col_offsets.append(offset)
		offset += w
	var total_width = offset
	for i in range(col_offsets.size()):
		col_offsets[i] -= total_width * 0.5
	
	var row_offsets = []
	offset = 0.0
	for h in row_heights:
		row_offsets.append(offset)
		offset += h
	var total_height = offset
	for i in range(row_offsets.size()):
		row_offsets[i] -= total_height * 0.5
	
	var positions = []
	for i in range(unit_count):
		var row = i / grid_size
		var col = i % grid_size
		var pos = center + Vector2(col_offsets[col], row_offsets[row])
		positions.append(pos)
	
	return positions

func preload_units():
	var unit_directories = DirAccess.open("res://units/").get_directories()
	for dir in unit_directories:
		get_unit_stats(dir)

func get_unit_stats(shortname):
	# This is quite complicated, but essentially instead of storing the res reference for textures, scenes and sounds
	# we are loading them and storing that reference into the unit_catelogue dictionary so we only have to load() each resource once,
	# and then we can use it multiple times.
	if not unit_catelogue.has(shortname):
		var json_stats = _root.load_json("res://units/"+shortname+"/"+shortname+".json")
		if json_stats != null:
			for stat in json_stats:
				if typeof(json_stats[stat]) == TYPE_STRING:
					if json_stats[stat].begins_with("res://"):
						json_stats[stat] = load(json_stats[stat])
				elif typeof(json_stats[stat]) == TYPE_ARRAY:
					for s in json_stats[stat]:
						if typeof(s) == TYPE_STRING:
							if s.begins_with("res://"):
								json_stats[stat].set(json_stats[stat].find(s), load(s))
						elif typeof(s) == TYPE_DICTIONARY:
							for ss in s:
								if typeof(json_stats[stat][json_stats[stat].find(s)][ss]) == TYPE_STRING:
									if json_stats[stat][json_stats[stat].find(s)][ss].begins_with("res://"):
										json_stats[stat][json_stats[stat].find(s)][ss] = load(json_stats[stat][json_stats[stat].find(s)][ss])
				
		unit_catelogue[shortname] = json_stats
	return unit_catelogue[shortname]
	
func globals_set(player, field, value):
	var player_key = "player_%d" % player
	if globals.has(player_key):
		globals[player_key].set(field, value)
	else:
		globals.set(player_key, global_template)
		globals[player_key].set(field, value)
	
func globals_get(player, field):
	var player_key = "player_%d" % player
	if globals.has(player_key):
		if globals[player_key].has(field):
			return globals[player_key][field]
		else:
			return null	
	else:
		return null	
		
func process_transactions(delta):
	var transaction = transactions.pop_front()		
	var runs = 0
	# Process transaction log, maximum of 10 per frame
	while transaction != null:
		runs += 1
		var current_funds = globals_get(transaction.player, "money")
		if current_funds == null:
			current_funds = 0
			
		var new_funds = current_funds
		if transaction.type == "refund" or transaction.type == "deposit":
			new_funds += transaction.value
		elif transaction.type == "withdrawal":
			new_funds -= transaction.value
			
		globals_set(transaction.player, "money", new_funds)
		if transaction.player == PLAYER:
			if get_tree().get_nodes_in_group("nodes_interface_game").size() > 0:
				get_tree().get_nodes_in_group("nodes_interface_game")[0].update_funds_display(new_funds)
				for button in get_tree().get_nodes_in_group("production_menu_buttons"):
					if button.production_cost_int <= new_funds:
						button.disabled = false
					else:
						button.disabled = true
					
		if runs > 10:
			break
		else:	
			transaction = transactions.pop_front()
			
func stamp_blueprint(shortname, constructor, build_pos, incoming_sprite):
	var stamp_template = Area2D.new()	
	
	constructor.related_template = stamp_template
	
	var texture_size = incoming_sprite.texture.get_size()
	var sprite_size = texture_size * incoming_sprite.scale	
	var stamp_template_shape = CollisionShape2D.new()
	stamp_template_shape.name = "CollisionShape2D"
	var stamp_template_circle = CircleShape2D.new()	
	stamp_template_circle.radius = max(sprite_size.x, sprite_size.y) / 2
	stamp_template_shape.shape = stamp_template_circle
	stamp_template.global_position = incoming_sprite.global_position
	incoming_sprite.position = Vector2(0,0)
	incoming_sprite.modulate = Color(1,1,1,0.5)
	
	stamp_template.add_child(incoming_sprite)
	stamp_template.add_child(stamp_template_shape)
	add_child(stamp_template)
	constructor.move_to_build(stamp_template)
	
	stamp_template.area_entered.connect(func(area):
		if area.name == "BodyCollision" and area.get_parent() == constructor:
			if constructor.build_target == stamp_template:
				if globals_get(constructor.player, "money") != null and get_unit_stats(shortname).production_cost <= globals_get(constructor.player, "money"):
					transactions.push_back({"player": constructor.player, "type": "withdrawal", "value": get_unit_stats(shortname).production_cost})
					var new_unit = spawn_unit(constructor.player, build_pos, shortname, null, 0)
					new_unit.play_sound("global_construction")
					constructor.build_target = new_unit
					constructor.clear_moves()
				else:
					if constructor.player == PLAYER:
						_interface_game.post_message(_interface_game.craft_message("NOT_ENOUGH_FUNDS", "error"))
				remove_child(stamp_template)
				stamp_template.queue_free()
	)

func process_construction(delta):
	var units_under_construction = units.filter(func(unit): return unit.construction_progress < 100)
	
	for unit_to_construct in units_under_construction:
		if unit_to_construct.assisters.filter(func(u): return u.stats.types.has("builder") and u.player == unit_to_construct.player).size() > 0:
			if unit_to_construct.construction_progress == 0 or unit_to_construct.get_node("StructureSprite").material == null or unit_to_construct.get_node("BodySprite").material == null:
				unit_to_construct.get_node("BodySprite").material = build_shader_material.duplicate()
				unit_to_construct.get_node("StructureSprite").material = build_shader_material.duplicate()
				
			var build_time = unit_to_construct.stats.production_time
			unit_to_construct.construction_progress += delta / build_time * 100
			unit_to_construct.get_node("BodySprite").material.set_shader_parameter("progress", unit_to_construct.construction_progress / 100)
			unit_to_construct.get_node("BodySprite").material.set_shader_parameter("time", Time.get_ticks_msec())			
			unit_to_construct.get_node("StructureSprite").material.set_shader_parameter("progress", unit_to_construct.construction_progress / 100)
			unit_to_construct.get_node("StructureSprite").material.set_shader_parameter("time", Time.get_ticks_msec())
			
			if unit_to_construct.construction_progress >= 95 and unit_to_construct.get_node("SoundEffectMechanical").playing == false:
				unit_to_construct.play_sound("global_built")
			
			if unit_to_construct.construction_progress >= 100:
				# Unassign this as a build target
				for builder in units.filter(func(u): return u.build_target == unit_to_construct):
					builder.build_target = null
				unit_to_construct.construction_completed()
				get_tree().get_nodes_in_group("nodes_interface_game")[0].update_build_options(true)
			
func process_income(delta):
	var hqs = units.filter(func(u): return u.stats.shortname == "hq" and u.carrying.oil.amount > 0)
	for hq in hqs:
		var income = hq.carrying.oil.amount
		hq.carrying.oil.amount = 0
		transactions.push_back({"player": hq.player, "type": "deposit", "value": income})
			
			
func play_sound(type):
	if not sound_effects_last.has(type):
		sound_effects_last.set(type, 0)
	if global_sounds.has(type):
		if sound_effects_last[type] < (Time.get_ticks_msec() - SOUND_EFFECT_COOLDOWN_MS):
			sound_effects_last[type] = Time.get_ticks_msec()
			$GlobalGameSound.stream = global_sounds[type]
			$GlobalGameSound.play()
			
func subdivide_kite(corners: Array, divisions: int):
	# corners ordered: top, right, bottom, left
	var top = corners[0]
	var right = corners[1]
	var bottom = corners[2]
	var left = corners[3]

	var points := []

	for y in range(divisions + 1):  # 0 to 4 if divisions = 4
		var t = y / float(divisions)

		# Interpolate between top-left and bottom-left (left edge)
		var start = top.lerp(left, t)
		# Interpolate between top-right and bottom-right (right edge)
		var end = right.lerp(bottom, t)

		for x in range(divisions + 1):
			var s = x / float(divisions)
			var point = start.lerp(end, s)
			points.append(point)

	return points
	
func player_number_outstanding_requirements(player, shortname):	
	if unit_catelogue[shortname].has("requires"):
		if unit_catelogue[shortname].requires == null or unit_catelogue[shortname].requires.size() == 0:
			return []
		else:
			var requirements = unit_catelogue[shortname].requires.duplicate()
			for requirement in unit_catelogue[shortname].requires:
				if units.filter(func(u): return u.player == player and u.stats.shortname == requirement and u.is_complete()).size() > 0:
					requirements.pop_at(requirements.find(requirement))
			
			return requirements
	else:
		return []
		
func is_point_inside_area(point: Vector2, area_name: String) -> Area2D:
	var space_state = get_world_2d().direct_space_state
	var params = PhysicsPointQueryParameters2D.new()
	params.position = point
	params.collide_with_areas = true
	var results = space_state.intersect_point(params, 32)
	for result in results:
		var area = result.get("collider")
		if area and area.name == area_name:
			return area # Return the Area2D node if it matches
	return null
	
func get_closest_corner_on_collision_shape(area: Area2D, point: Vector2) -> Vector2:
	var shape_node := area.get_node_or_null("CollisionShape2D")
	if not shape_node:
		print("no shape node")
		return point

	var shape = shape_node.shape
	if shape == null:
		print("no shape")
		return point

	var corners: PackedVector2Array = []
	var shape_transform = shape_node.global_transform

	if shape is RectangleShape2D:
		var extents = shape.size * 0.5
		corners = [
			Vector2(-extents.x, -extents.y),
			Vector2(extents.x, -extents.y),
			Vector2(extents.x, extents.y),
			Vector2(-extents.x, extents.y),
		]
	elif shape is ConvexPolygonShape2D:
		corners = shape.points
	elif shape is CircleShape2D:
		var center = shape_transform.origin
		var dir = point - center
		if dir.length() == 0:
			return center # fallback if directly in the center
		# For circles we want to go just inside them (half radius)	
		#return center + dir.normalized() * shape.radius		
		return center + dir.normalized() * (shape.radius / 2)		
	else:
		return point # Unsupported shape

	var transform = shape_node.global_transform
	var closest_corner = point
	var min_dist_sq = INF

	for corner in corners:
		var world_pos = transform * corner
		var dist_sq = point.distance_squared_to(world_pos)
		if dist_sq < min_dist_sq:
			min_dist_sq = dist_sq
			closest_corner = world_pos

	return closest_corner
	
func add_objective(player = 1, type := "primary", status := "active", text := "Defeat all enemies", win_conditions := [], loss_conditions := []):
	var new_objective = {
		"player": player,
		"type": type,
		"status": status,
		"content": text,
		"node": null,
		"win_conditions": win_conditions,
		"loss_conditions": loss_conditions,
	}
	
	objectives.push_back(new_objective)	
	
func objective_query(query):
	if not query.has("player") or not query.has("condition"):
		print("Invalid objective query")
		
	var player = query.player
	var condition = query.condition	
	var entity = query.entity if query.has("entity") else null
	var count = query.count if query.has("count") else 1

	var matches = 0
	if condition == "has":
		for unit in units:
			if unit.player == player and entity == unit.stats.shortname and unit.is_complete():
				matches += 1
				
		if matches >= count:
			return true		
	elif condition == "hasnot":
		for unit in units:
			if unit.player == player and entity == unit.stats.shortname:
				matches += 1
				
		if matches < count:
			return true	
	elif condition == "hamstrung":
		for unit in units:
			if unit.player == player and unit.stats.types.has("production"):
				matches += 1
				
		if matches < count:
			return true
	elif condition == "destroyed":
		for unit in units:
			if unit.player == player:
				matches += 1
				
		if matches < count:
			return true	
		
	return false		
		
func process_objectives():
	if started_at != null:
		var objectives_copy = objectives.duplicate(true)
		
		for objective in objectives:
			if objective.status == "active":
				# Check Win Conditions
				if objective.win_conditions.size() > 0:	
					var wins = 0		
					for query in objective.win_conditions:
						if objective_query(query):
							wins += 1
					if wins == objective.win_conditions.size():
						objective.status = "completed"
						
				# Check Loss Conditions		
				if objective.status != "completed" and objective.loss_conditions.size() > 0:	
					var losses = 0		
					for query in objective.loss_conditions:
						if objective_query(query):
							losses += 1
					if losses == objective.loss_conditions.size():
						objective.status = "failed"
				
		for player in range(1,3):				
			var incomplete_primary = objectives.filter(func(obj): return obj.player == player and obj.type == "primary" and obj.status == "active")
			if incomplete_primary.size() == 0:
				if player == PLAYER:
					_root.game_end(true, [])
				else:
					_root.game_end(false, [])	
				
			var failed_primary = objectives.filter(func(obj): return obj.player == player and obj.type == "primary" and obj.status == "failed")
			if failed_primary.size() > 0:
				if player != PLAYER:
					_root.game_end(true, [])
				else:
					_root.game_end(false, [])					
				
		if objectives_copy != objectives:
			_interface_game.post_message(_interface_game.craft_message("OBJECTIVES_UPDATED", "notification"))				


func _on_objective_check_timer_timeout() -> void:
	process_objectives()
	
func process_visible_units_for_player():
	for unit in units.filter(func(u): return u.player != PLAYER):
		if sight[str(PLAYER)].has(unit):
			unit.show()
		else:
			unit.hide()		

func process_unit_deaths():
	var fifteen_seconds_ago = Time.get_ticks_msec() - 15000
	var recent_unit_deaths = unit_deaths.filter(func(d): return d > fifteen_seconds_ago)
	if recent_unit_deaths.size() > 1:
		_root.music_theme = "battle"
	else:	
		_root.music_theme = "peace"	
			
