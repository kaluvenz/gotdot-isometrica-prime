extends TileMapLayer
var _engine
var _has_run_setup = false
var _interface_game = null


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_engine = get_tree().get_nodes_in_group("nodes_engine")[0]
	_engine.transactions.push_back({"player": _engine.PLAYER, "type": "deposit", "value": 10000})

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if _has_run_setup == false:
		_setup()
		
func _setup():
	_has_run_setup = true
	_engine.add_objective(1, "primary", "active", "Destroy the enemy mining operation", [{
		"player": 2,
		"condition": "hamstrung"
	}],
	[{
		"player": 1,
		"condition": "destroyed"
	}])
	_engine.add_objective(1, "secondary", "active", "Build a Supply Depot", [{
		"player": 1,
		"condition": "has",
		"entity": "warehouse",
		"count": 1
	}])
	_engine.add_objective(1, "secondary", "active", "Build three oil bowsers", [{
		"player": 1,
		"condition": "has",
		"entity": "bowser",
		"count": 3
	}])
	_engine.add_objective(2, "primary", "active", "Destroy the enemy", [{
		"player": 1,
		"condition": "destroyed"
	}],
	[{
		"player": 2,
		"condition": "destroyed"
	}])
	
	_engine.spawn_unit(_engine.PLAYER, Vector2(128,128), "hq")
	_engine.spawn_unit(_engine.PLAYER, Vector2(256,128), "squad_basic")
	_engine.spawn_unit(_engine.PLAYER, Vector2(384,128), "squad_basic")
	_engine.spawn_unit(_engine.PLAYER, Vector2(512,128), "squad_basic")
	_engine.spawn_unit(2, Vector2(0,600), "tank_medium")
	_engine.spawn_unit(2, Vector2(100,600), "tank_medium")
	_engine.spawn_unit(2, Vector2(200,400), "tank_medium")
	_engine.spawn_unit(2, Vector2(1000,1000), "hq")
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
	_engine.started_at = Time.get_ticks_msec()
