extends Node2D
var game_engine
var interface
var menu_instance
var loading_screen
var last_level


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	add_to_group("nodes_root")		
	load_menu()
	initiate_loading_screen()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
	
func _input(event):
	if is_instance_valid(game_engine):
		if Input.is_action_just_pressed("ui_pause"):
			if get_tree().paused == true:
				unpause()
			else:
				pause()	
	
func initiate_loading_screen():	
	loading_screen = load("res://ui/loading.tscn").instantiate()	
	add_child(loading_screen)	
	
func initiate_game_engine(map):
	
	if is_instance_valid(menu_instance):
		menu_instance.queue_free()
		await get_tree().process_frame
	
	game_engine = load("res://engine.tscn").instantiate()
	game_engine.current_map = map
	add_child(game_engine)
	
func load_json(jsonPath):
	var file = FileAccess.open(jsonPath, FileAccess.READ)
	if file:
		var text = file.get_as_text()
		var data = JSON.parse_string(text)
		if typeof(data) == TYPE_DICTIONARY:
			return data
		elif typeof(data) == TYPE_ARRAY:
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
	
func game_end(is_successful, statistics):
	pass	

func load_menu():
	menu_instance = preload("res://ui/menu.tscn").instantiate()
	add_child(menu_instance)

func play_level(level):
	last_level = level	
	var fade_tween = create_tween()
	fade_tween.tween_property($MusicPlayer, "volume_db", -80, 2)
	if level == 1:
		initiate_game_engine("greenfingers")
	else:
		initiate_game_engine("foxhole")
	
	
func quit():
	interface.queue_free()
	game_engine.queue_free()
	menu_instance.queue_free()
	await get_tree().process_frame
	load_menu()
	
func restart():
	interface.queue_free()
	game_engine.queue_free()
	menu_instance.queue_free()
	await get_tree().process_frame
	play_level(last_level)		
	
func pause():
	menu_instance = load("res://ui/menu_pause.tscn").instantiate()
	add_child(menu_instance)
	get_tree().paused = true

func unpause():
	get_tree().paused = false
	menu_instance.queue_free()	
