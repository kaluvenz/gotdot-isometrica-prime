extends TileMapLayer
var _engine
var _map
var _has_run_setup = false
var brain = null
var brain2 = null
var build_locations = [{
	"player": 1,
	"coords": [Vector2(-23, 5),  Vector2(-23, -3), Vector2(-21, -7), Vector2(-18, -14), Vector2(-15,-12), Vector2(-19,-9), Vector2(-15,3)]
},
{
	"player": 2,
	"coords": [Vector2(23, 4),  Vector2(23, -6), Vector2(20, 9), Vector2(20, -13), Vector2(17,-18), Vector2(17,16), Vector2(15,-2)]
}]

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_engine = get_tree().get_nodes_in_group("nodes_engine")[0]
	_engine.transactions.push_back({"player": _engine.PLAYER, "type": "deposit", "value": 8000})
	_engine.transactions.push_back({"player": 2, "type": "deposit", "value": 8000})
	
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
	_engine.spawn_unit(2, map_to_local(Vector2(25,-1)), "hq")
	
	brain = load("res://brain.tscn").instantiate()
	brain.player = 1
	_engine.add_child(brain)

	brain2 = load("res://brain.tscn").instantiate()
	brain2.player = 2
	_engine.add_child(brain2)	
