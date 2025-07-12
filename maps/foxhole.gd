extends TileMapLayer
var _engine
var _map
var _has_run_setup = false
var brain = null

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_engine = get_tree().get_nodes_in_group("nodes_engine")[0]
	_engine.transactions.push_back({"player": _engine.PLAYER, "type": "deposit", "value": 10000})
	
	_map = get_tree().get_nodes_in_group("nodes_map")[0]
	_map.slab_atlas = 17
	_map.slab_atlas_coords = Vector2(0,4)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if _has_run_setup == false:
		_setup()
		
func _setup():
	_has_run_setup = true
	
	_engine.spawn_unit(_engine.PLAYER, map_to_local(Vector2(-25,1)), "hq")
	#_engine.spawn_unit(_engine.PLAYER, Vector2(300,100), "recon_depot")
	#_engine.spawn_unit(_engine.PLAYER, map_to_local(get_used_cells().pick_random()), "squad")
	#_engine.spawn_unit(_engine.PLAYER, map_to_local(get_used_cells().pick_random()), "hq")
	#_engine.spawn_unit(_engine.PLAYER, map_to_local(get_used_cells().pick_random()), "compound")
	#_engine.spawn_unit(_engine.PLAYER, map_to_local(get_used_cells().pick_random()), "recon_depot")
	#_engine.spawn_unit(_engine.PLAYER, map_to_local(get_used_cells().pick_random()), "armor_depot")
	#_engine.spawn_unit(_engine.PLAYER, map_to_local(get_used_cells().pick_random()), "radar")
	#_engine.spawn_unit(_engine.PLAYER, map_to_local(get_used_cells().pick_random()), "warehouse")
	#_engine.spawn_unit(_engine.PLAYER, map_to_local(get_used_cells().pick_random()), "outpost")
	#_engine.spawn_unit(_engine.PLAYER, map_to_local(get_used_cells().pick_random()), "pumpjack")
	#
	#_engine.spawn_unit(2, map_to_local(get_used_cells().pick_random()), "squad")
	#_engine.spawn_unit(2, map_to_local(get_used_cells().pick_random()), "hq")
	#_engine.spawn_unit(2, map_to_local(get_used_cells().pick_random()), "compound")
	#_engine.spawn_unit(2, map_to_local(get_used_cells().pick_random()), "recon_depot")
	#_engine.spawn_unit(2, map_to_local(get_used_cells().pick_random()), "armor_depot")
	#_engine.spawn_unit(2, map_to_local(get_used_cells().pick_random()), "radar")
	#_engine.spawn_unit(2, map_to_local(get_used_cells().pick_random()), "warehouse")
	#_engine.spawn_unit(2, map_to_local(get_used_cells().pick_random()), "outpost")	
	_engine.spawn_unit(2, map_to_local(Vector2(-8,21)), "outpost")
	_engine.spawn_unit(2, map_to_local(Vector2(0,6)), "outpost")
	_engine.spawn_unit(2, map_to_local(Vector2(7,14)), "outpost")
	_engine.spawn_unit(2, map_to_local(Vector2(-14,22)), "outpost")
	_engine.spawn_unit(2, map_to_local(Vector2(0,30)), "outpost")
	_engine.spawn_unit(2, map_to_local(Vector2(23, -2)), "hq")
	_engine.spawn_unit(2, map_to_local(Vector2(22,5)), "radar")
	_engine.spawn_unit(2, map_to_local(Vector2(22,-8)), "warehouse")
	_engine.spawn_unit(2, map_to_local(Vector2(18,-3)), "pumpjack")
	_engine.spawn_unit(2, map_to_local(Vector2(8,-27)), "pumpjack")
	_engine.spawn_unit(2, map_to_local(Vector2(6,32)), "pumpjack")
	_engine.spawn_unit(2, map_to_local(Vector2(-1,42)), "pumpjack")
	var tank1 = _engine.spawn_unit(2, map_to_local(Vector2(23,3)), "tank_medium")
	var tank2 = _engine.spawn_unit(2, map_to_local(Vector2(21,3)), "tank_medium")
	var tank3 = _engine.spawn_unit(2, map_to_local(Vector2(19,3)), "tank_medium")
	
	brain = load("res://brain.tscn").instantiate()
	brain.player = 1
	_engine.add_child(brain)
