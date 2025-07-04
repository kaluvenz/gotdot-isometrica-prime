class_name GameEngine
extends Node2D
var game_map
var _root
var units = []
const PLAYER = 1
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


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	add_to_group("nodes_engine")
	_root = get_tree().get_nodes_in_group("nodes_root")[0]
	
	game_map = load("res://map.tscn").instantiate()
	add_child(game_map)
	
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
	
	preload_units()

	
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	
	var pos = Vector2(-600,-600)
	var starting_units = 12
	if units.size() < starting_units:
		for i in range(units.size(),starting_units):
			spawn_unit((i % 2)+1, pos + Vector2(i * 200, i * 200))
			
	process_transactions(delta)		
	
func spawn_unit(player, pos: Vector2, shortname = null):
	var unit_scene
	if shortname == null:
		shortname = ['command', 'jeep', 'squad'].pick_random()
		
	if shortname == "squad":
		unit_scene = load("res://units/squad/squad.tscn")
	else:
		unit_scene = load("res://unit.tscn")
	
	var unit_instance = unit_scene.instantiate()
	unit_instance.visible = false
	unit_instance.player = player
	unit_instance.global_position = pos
	unit_instance.stats = get_unit_stats(shortname)
	unit_instance.ref = Time.get_ticks_usec()	
	game_map.add_child(unit_instance)
	units.push_front(unit_instance)
	
	return unit_instance
	
		
func _input(event):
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

	var result = get_world_2d().direct_space_state.intersect_point(query, 1)

	if result.size() > 0:
		return result[0].get("collider").get_parent()  # The actual node
	return null	
	
#func move_units(selected_units, point, mode):
#	for mu in selected_units:
#		mu.move_to_point(point, mode)

func move_units(selected_units, point, mode):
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
		
