extends Node2D
var _root
var _engine
var playable_area
var map_name = "default"



# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	add_to_group("nodes_map")
	_root = get_tree().get_nodes_in_group("nodes_root")[0]
	_engine = get_tree().get_nodes_in_group("nodes_engine")[0]
	
	var map_instance = load("res://maps/"+map_name+".tscn").instantiate()
	add_child(map_instance)
	
	var tile_size = $Terrain.tile_set.tile_size
	var used_rect = $Terrain.get_used_rect()
	playable_area = Vector2(used_rect.size.x * tile_size.x,  used_rect.size.y * tile_size.y)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
