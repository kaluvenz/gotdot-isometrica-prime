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
	
func load_json(jsonPath):
	var file = FileAccess.open(jsonPath, FileAccess.READ)
	if file:
		var text = file.get_as_text()
		var data = JSON.parse_string(text)
		if typeof(data) == TYPE_DICTIONARY:
			return data
		else:
			return null	

func _debug_draw(point):
	var color_rect = ColorRect.new()
	color_rect.global_position = point
	color_rect.color = Color.RED
	color_rect.size = Vector2(4,4)
	color_rect.z_index = 4096
	add_child(color_rect)
