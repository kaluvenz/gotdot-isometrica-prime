extends Node2D
var game_engine


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	add_to_group("nodes_root")
	game_engine = load("res://engine.tscn").instantiate()
	add_child(game_engine)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
