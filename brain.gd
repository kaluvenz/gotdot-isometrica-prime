extends Node
var player
var problems
var problem_template = {
	
}
var solutions
var solution_template = {
	"problem": null,
	"action": "build",
	"count": 1
}
var plan_current = null
var plans = null
var stocktake_done = false
var _root
var _engine
var _map
var rng
var build_locations = []
var build_locations_used = []
var known_building_positions = []
var known_last_enemy_positions = []
var map_keypoints = []
var unused_oil_tiles = []
var debug = false
var default_rally = null

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_root = get_tree().get_nodes_in_group("nodes_root")[0]
	_engine = get_tree().get_nodes_in_group("nodes_engine")[0]
	_map = get_tree().get_nodes_in_group("nodes_map")[0]
	rng = RandomNumberGenerator.new()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if stocktake_done == false:		
		stocktake_do()

func _on_plan_timeout() -> void:
	plan_do()


func _on_act_timeout() -> void:
	act_do()


func _on_react_timeout() -> void:
	react_do()

# Take a look at what we have
func stocktake_do():
	if plans == null:
		plans = _root.load_json("res://plan_default.json")
		$Plan.start()
		$Act.start()
		$React.start()
		plan_do()	
		build_locations = _map.get_node("Terrain").build_locations.filter(func(l): return l.player == player)[0].coords
		stocktake_done = true
		unused_oil_tiles = _map.oil_tiles.duplicate(true)
		var used_cells = _map.get_node("Terrain").get_used_cells()
		var cell_count = 0
		for cell in used_cells:
			cell_count += 1
			if cell_count % 10 == 0:
				map_keypoints.push_back(cell)

# Decide on our strategy for the next minute
func plan_do():	
	plan_current = 	plan_choose()
	# "Forget" last enemy unit positions (as they are probably outdated)
	known_last_enemy_positions = []
	_log("Chosen plan: "+ plan_current.name)
	
# Act on our strategy	
func act_do():
	# First we try to satisfy our plan requirements
	var requirements = plan_current.requires.build
	for requirement in requirements:
		var count = 1
		var shortname = requirement
		if requirement.contains("*"):
			var requirement_array = requirement.split("*")
			shortname = requirement_array[0]
			count = int(requirement_array[1])
		if not have_unit(shortname, count, true):	
			_log("I want "+ shortname+ " * "+ str(count)+ "!")
			
			# Look for types
			if shortname == shortname.to_upper():
				var allowed_to_build = allowed_to_build()
				var want_to_build = []
				for unit_entry in _engine.unit_catelogue:
					if _engine.unit_catelogue[unit_entry] != null and _engine.unit_catelogue[unit_entry].production_cost <= _engine.globals_get(player, "money") and _engine.unit_catelogue[unit_entry].types.has(shortname.to_lower()) and allowed_to_build.has(unit_entry):
						want_to_build.push_back(unit_entry)				
				shortname = want_to_build.pick_random()
				_log("I can afford and have the tech for: "+ str(shortname))
			# Can i build it?
			var production_units = _engine.units.filter(func(u): return u.player == player and u.stats.has("production_options") and u.stats.production_options.has(shortname) and u.is_complete())	
			for production_unit in production_units:
				if production_unit.stats.types.has("builder"):
					if production_unit.build_target == null:
						# This is a terrible way to find a location to build, but it's just a placeholder
						var new_structure_position						
						var build_coords
						
						if shortname == "pumpjack":
							var builder_tile = _map.get_node("Terrain").local_to_map(production_unit.global_position)
							var oil_tiles = unused_oil_tiles
							oil_tiles.sort_custom(func(a, b): return builder_tile.distance_to(a.cell) < builder_tile.distance_to(b.cell))
							build_coords = unused_oil_tiles.pop_at(0).cell
							new_structure_position = _map.get_node("Terrain").map_to_local(build_coords)
							
							_log("Constructing "+ shortname+ " on the closet oil tile to my current location")
						else:
							
							build_coords = get_build_location()
							
							if build_coords != null:
								new_structure_position = _map.get_node("Terrain").map_to_local(build_coords)
							else:
								new_structure_position = production_unit.global_position
							
							_log("Constructing "+ shortname+ " at this random position from my current location "+ str(new_structure_position))
						
						var new_unit = _engine.spawn_unit(player, new_structure_position, shortname, null, 0)
						new_unit.meta_data.set('tile_coords', build_coords)
						if default_rally != null:
							new_unit.rally_point = default_rally
						production_unit.clear_moves()
						production_unit.move_to_build(new_unit)
				else:
					_log("Adding "+ shortname+ " to the production queue of "+ production_unit.stats.shortname)
					production_unit.build_queue_item_add(shortname)
	
			
			
	# Now we try to accomplish our job
	if plan_current.has("job"):
		if plan_current.job.has("locate"):
			# We want to look for any enemy production buildings
			if known_building_positions.size() == 0:
				# Send some units to go find them
				for unit in _engine.units.filter(func(u): return u.player == player and u.stats.shortname == "jeep" and u.task != "locate"):
					_log("Sending "+ unit.ref+ " ("+ unit.stats.shortname+") out to scout")
					for key_point in map_keypoints:
						unit.task = "locate"
						unit.move_to_point(_map.get_node("Terrain").map_to_local(key_point), Unit.MOVE_MODE_APPEND)
					map_keypoints.reverse()	
			
		if plan_current.job.has("hold"):
			pass
						
		if known_building_positions.size() > 0:
			var close_known_enemy_building_positions = known_building_positions.duplicate()	
			var my_producers = _engine.units.filter(func(u): return u.player == player and u.stats.types.has("production"))
			if my_producers.size() > 0:
				close_known_enemy_building_positions.sort_custom(func(a,b): return my_producers[0].global_position.distance_to(a) < my_producers[0].global_position.distance_to(b))
				if close_known_enemy_building_positions.size() > 3:
					close_known_enemy_building_positions.resize(3)
			
					
			# Take up to 3 of our units that arn't doing anything, and send them to harrass a known structure position			
			if plan_current.job.has("harass"):
				var limit = 3
				var harassers = _engine.units.filter(func(u): return u.player == player and u.task == "harass")
				if close_known_enemy_building_positions.size() > 0:
					if harassers.size() < limit:
						var random_enemy_building_position = close_known_enemy_building_positions.pick_random()
						var unit_list = []
						var orders_given = 0
						for free_unit in _engine.units.filter(func(u): return u.player == player and u.stats.types.has("combat") and u.movement_destinations.size() == 0):
							if harassers.size() + orders_given < limit:
								_log("Sending "+ free_unit.ref+ " ("+ free_unit.stats.shortname+") out to harass")
								free_unit.task = "harass"
								unit_list.push_back(free_unit)
								orders_given += 1
						if unit_list.size() > 0:
							_engine.move_units(unit_list, random_enemy_building_position, Unit.MOVE_MODE_REPLACE)
				
			if plan_current.job.has("strike"):
				var limit = 6
				var harassers = _engine.units.filter(func(u): return u.player == player and u.task == "strike")
				if close_known_enemy_building_positions.size() > 0:
					if harassers.size() < limit:
						var random_enemy_building_position = close_known_enemy_building_positions.pick_random()
						var unit_list = []
						var orders_given = 0
						for free_unit in _engine.units.filter(func(u): return u.player == player and u.stats.types.has("combat") and u.movement_destinations.size() == 0):
							if harassers.size() + orders_given < limit:
								_log("Sending "+ free_unit.ref+ " ("+ free_unit.stats.shortname+") out to strike")
								free_unit.task = "strike"
								unit_list.push_back(free_unit)
								orders_given += 1
						if unit_list.size() > 0:
							_engine.move_units(unit_list, random_enemy_building_position, Unit.MOVE_MODE_REPLACE)
					
# React to unexpected events
func react_do():
	# Register our knowledge of enemy structures
	for visible_unit in _engine.sight[str(player)]:
		if visible_unit.stats.types.has("structure"):
			if not known_building_positions.has(visible_unit.global_position):
				known_building_positions.push_back(visible_unit.global_position)
		else:
			if not known_last_enemy_positions.has(visible_unit.global_position):
				known_last_enemy_positions.push_back(visible_unit.global_position)
				
	# If we have any unbuilt buildings that don't have any building assisters, assign a construction unit to one of them			
	for unbuild_building in _engine.units.filter(func(u): return u.player == player and u.stats.types.has("structure") and u.is_complete() == false):
		if unbuild_building.assisters.filter(func(u): return u.player == player and u.stats.types.has("builder")).size() == 0:
			var free_constructors = _engine.units.filter(func(u): return u.player == player and u.stats.types.has("builder") and u.build_target == null)
			if free_constructors.size() > 0:
				free_constructors.pick_random().move_to_build(unbuild_building)
				
	var agressors = []			
	# Defend our infrastructure by checking for agressors in sight range of our important units
	for critical_unit in _engine.units.filter(func(u): return u.player == player and (u.stats.types.has("structure") or u.stats.types.has("builder") or u.stats.types.has("collector"))):
		# What can our critical units see?
		for interloper in critical_unit.sight:
			_log(interloper.ref + " is visible to " + critical_unit.ref)
			# Are those things we can see targeting us?
			if interloper.target_oppertunity == critical_unit or interloper.target_current == critical_unit:
				agressors.push_back(interloper)
	
	# Tell our free units to attack those aggressors
	if agressors.size() > 0:					
		for free_unit in _engine.units.filter(func(u): return u.player == player and u.stats.types.has("combat")):
			if free_unit.target_current != null:
				_log(free_unit.ref + " is busy with target")
			elif free_unit.movement_destinations.size() > 0:
				_log(free_unit.ref + " is busy with move")
			else:
				_log(free_unit.ref + " now assigned to agressor")
				free_unit.target_current = agressors.pick_random()
	
func _log(message):
	if debug == true:
		print(message)

func plan_choose():
	# Make sure we have a default backup plan
	var possible_plan = 	{
		"name": "idle",
		"requires": {
				"build": [],
				"money": 0,
			}
	}
	
	for plan in plans:
		possible_plan = plan
		var requirements_met = true
		var requirements = plan.requires.build
		for requirement in requirements:
			var count = 1
			var shortname = requirement
			if requirement.contains("*"):
				var requirement_array = requirement.split("*")
				shortname = requirement_array[0]
				count = int(requirement_array[1])
			if not have_unit(shortname, count):	
				requirements_met = false
				break
		if requirements_met == false:
			break
				
	return possible_plan

func have_unit(shortname, count := 1, include_queued = false):
	var query
	var found = 0
	# shortnames in UPPERCASE are treated as unit types
	if include_queued == true:
		if shortname == shortname.to_upper():
			query = _engine.units.filter(func(u): return u.player == player and u.stats.types.has(shortname.to_lower()))
		else:
			query = _engine.units.filter(func(u): return u.player == player and u.stats.shortname == shortname)
	
		found += query.size()
		
		var production_units = _engine.units.filter(func(u): return u.player == player and u.stats.types.has("production"))
		for production_unit in production_units:
			for production_queue_item in production_unit.production_queue:
				if shortname == shortname.to_upper():
					if _engine.unit_catelogue[production_queue_item.shortname].types.has(shortname.to_lower()):
						found += 1
				else:
					if production_queue_item.shortname == shortname:
						found += 1
	else:
		if shortname == shortname.to_upper():
			query = _engine.units.filter(func(u): return u.player == player and u.stats.types.has(shortname.to_lower()) and u.is_complete())
		else:
			query = _engine.units.filter(func(u): return u.player == player and u.stats.shortname == shortname and u.is_complete())		
		found += query.size()	
		
	if found >= count:
		return true
	else:
		return false
		
func allowed_to_build():
	var has_tech = []
	for shortname in _engine.unit_catelogue:
		if _engine.unit_catelogue[shortname] != null and _engine.player_number_outstanding_requirements(player, shortname).size() == 0:
			has_tech.push_back(shortname)
	return has_tech		

func get_build_location():
	build_locations_used = []
	for unit in _engine.units.filter(func(u): return u.player == player and u.stats.types.has("structure") and u.meta_data.has("tile_coords")):
		build_locations_used.push_front(unit.meta_data.get("tile_coords"))
	
	for build_location in build_locations:
		if not build_locations_used.has(build_location):
			return build_location
