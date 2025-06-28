extends Node2D
var game_engine
var interface


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	add_to_group("nodes_root")
	game_engine = load("res://engine.tscn").instantiate()
	add_child(game_engine)
	
	interface = load("res://interface_game.tscn").instantiate()
	add_child(interface)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
	
func pause():
	#menu_instance = load("res://menu_pause.tscn").instantiate()
	#add_child(menu_instance)
	get_tree().paused = true

func unpause():
	get_tree().paused = false
	#menu_instance.queue_free()			
