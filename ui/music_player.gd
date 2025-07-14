extends Panel
var _root


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_root = get_tree().get_nodes_in_group("nodes_root")[0]


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_play_pressed() -> void:
	if _root.audio_player.playing == false:
		if _root.audio_player.stream_paused == true:
			_root.audio_player.stream_paused = false
		else:	
			_root.audio_player.stream_paused = false		
			_root.audio_player.play()
	else:
		if _root.audio_player.stream_paused == false:
			_root.audio_player.stream_paused = true
		else:
			_root.audio_player.stream_paused = false		

func _on_stop_pressed() -> void:
	_root.audio_player.stop()

func _on_skip_pressed() -> void:
	_root.skip_track()


func _on_volume_value_changed(value: float) -> void:
	if value <= 0:
		_root.audio_player.volume_db = -80  # Mute
	else:
		_root.audio_player.volume_db = linear_to_db(value / 100.0)	
	_root.last_volume_level = _root.audio_player.volume_db
