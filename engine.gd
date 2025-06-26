extends Node2D
var game_map
var units = []


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	add_to_group("nodes_engine")
	game_map = load("res://map.tscn").instantiate()
	add_child(game_map)

	spawn_unit()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
	
func spawn_unit():
	var unit = load("res://unit.tscn").instantiate()
	add_child(unit)
	units.push_front(unit)
	unit.set_size(300)
		
