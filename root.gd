extends Node2D
var game_engine
var interface
var menu_instance
var loading_screen
var last_level
var playlist = []
var current_track = 0
var current_track_name
var last_volume_level
var music_theme = "intro"
var fade_tween = create_tween()
@onready var audio_player = $MusicPlayer


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	add_to_group("nodes_root")
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), -6)	
	music_player_init()			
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
	$Camera2D.global_position = Vector2(0,0)
	menu_instance = preload("res://ui/menu.tscn").instantiate()
	add_child(menu_instance)

func play_level(level):
	last_level = level
	last_volume_level = $MusicPlayer.volume_db			
	fade_tween.tween_property($MusicPlayer, "volume_db", -80, 2)
	initiate_game_engine("foxhole")
	#if level == 1:
		#initiate_game_engine("greenfingers")
	#else:
		#initiate_game_engine("foxhole")
	
	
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
	
func music_player_init():
	playlist = load_playlist()
	play_track(pick_suitable_track().pick_random())

func play_track(index):
	if index != null:
		if index >= 0 and index < playlist.size():
			current_track_name = playlist[index].name
			audio_player.stream = playlist[index].resource
			audio_player.play()

func skip_track():
	current_track += 1
	if current_track >= playlist.size():
		current_track = 0
	play_track(current_track)	

func get_current_track_name():
	return current_track_name
	
func load_playlist() -> Array:
	var playlist := []
	playlist.push_back({
		"name": "Isometrica Theme",
		"resource": load("res://music/isometrica.mp3"),
		"tags": ["intro", "battle"]
	})
	playlist.push_back({
		"name": "March of the Steel Beasts",
		"resource": load("res://music/march-of-the-steel-beasts.mp3"),
		"tags": ["battle"]
	})	
	playlist.push_back({
		"name": "Shadows in the Forge",
		"resource": load("res://music/shadows-in-the-forge.mp3"),
		"tags": ["peace"]
	})	
	playlist.push_back({
		"name": "Rusted Resolve",
		"resource": load("res://music/rusted_resolve.mp3"),
		"tags": ["peace"]
	})	
	playlist.push_back({
		"name": "From Fragments to Ashes",
		"resource": load("res://music/from-fragments-to-ashes.mp3"),
		"tags": ["battle"]
	})
	playlist.push_back({
		"name": "No Warning for War",
		"resource": load("res://music/no-warning-for-war.mp3"),
		"tags": ["battle"]
	})	
	
	return playlist	


func _on_music_player_finished() -> void:
	var suitable_indexes = pick_suitable_track(current_track_name)	
				
	if suitable_indexes.size() > 0:
		play_track(suitable_indexes.pick_random())
		
func pick_suitable_track(exclude = null):
	var suitable_indexes = []
	# Look for a track in the appropiate style
	for track in playlist:
		if track.tags.has(music_theme) and (exclude == null or (exclude != null and track.name != exclude)):				
			suitable_indexes.push_back(playlist.find(track))
	
	# Look for any track		
	if suitable_indexes.size() == 0:
		for track in playlist:
			if track.name != current_track_name:				
				suitable_indexes.push_back(playlist.find(track))
				
	return suitable_indexes		
