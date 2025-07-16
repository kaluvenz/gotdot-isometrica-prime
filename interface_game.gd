extends CanvasLayer
var _root
var _engine
var _map
var current_cursor
var valid_cursors = ["move", "attack", "select", "repair"]
var display_build_options_for = null
@onready var tween := create_tween()
@onready var money_label := $GameUI/SidebarUI/HBoxContainer/VBoxContainer/RichTextLabel
@onready var message_holder := $GameUI/TabContainer/MessageUI/HBoxContainer/MessageContainer
@onready var message_history_holder := $GameUI/TabContainer/MessageUI/HBoxContainer/MessageContainerOld
@onready var objective_holder := $GameUI/TabContainer/Objectives/HBoxContainer/ObjectivesScroll/Objectives
@export var message_scene: PackedScene
@export var objective_scene: PackedScene
var displayed_funds := 0
var	placement_mode = false
var	placement_unit_shortname = null
var	placement_unit_constructor = null
var	placement_sprite = null
var placement_blocked = null
var placement_position = Vector2(0,0)
var sound_timer: Timer
var fade_tween: Tween
var is_fading := false
var messages = []
var message_types = {
	"notification": {},
	"error": {},
	"objective": {},
}
var message_presets = {
	"WELCOME": "Welcome to Isometrica",
	"OBJECTIVES_UPDATED": "Objectives updated",
	"NOT_ENOUGH_FUNDS": "Insufficent Funds",
	"UNMET_REQUIREMENTS": "You do not meet the requirements (missing ___MISSING___)"
}
var destination_markers = {}
var music_ui

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	add_to_group("nodes_interface_game")
	_root = get_tree().get_nodes_in_group("nodes_root")[0]
	_engine = get_tree().get_nodes_in_group("nodes_engine")[0]
	_map = get_tree().get_nodes_in_group("nodes_map")[0]
	
	$GameUI/SidebarUI/HBoxContainer/VBoxContainer/Control/MinimapRect.texture = _engine.get_node("MapSubViewport").get_texture()
	
	# Create the timer and tween dynamically
	sound_timer = Timer.new()
	sound_timer.one_shot = true
	sound_timer.wait_time = 1.0
	sound_timer.timeout.connect(_on_sound_timeout)
	add_child(sound_timer)

	fade_tween = create_tween()	
	
	$GameUI/TabContainer.get_tab_bar().set_tab_title(0, "Message Log")
	$GameUI/TabContainer.get_tab_bar().set_tab_title(1, "Objectives")
		
	music_ui = $GameUI/SidebarUI/HBoxContainer/VBoxContainer/MusicPlayer/MusicContainer
	music_ui.get_node("VBoxContainer/Volume").value = db_to_linear(_root.audio_player.volume_db) * 100	
	
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	update_cursor()
	update_minimap()
	update_build_options(false)
	update_music_player()
	draw_placement()
	for unit in _engine.units:
			if unit.player == _engine.PLAYER and unit.selected == true:
				draw_destination_marker(unit)
			elif unit.player == _engine.PLAYER and unit.selected == false:
				hide_destination_marker(unit) 		
	
func post_message(message: Dictionary):
	var live_message = message_scene.instantiate()	
	var log_message = message_scene.instantiate()	
	live_message.content = message
	live_message.duration = 5.0
	
	log_message.content = message
	
	
	message_holder.add_child(live_message)
	message_history_holder.get_node("MessagesScroll/Messages").add_child(log_message)
	messages.push_back(message)
	
func craft_message(content, type, replacements: Dictionary = {}):
	var message_text
	var message_type
	if message_presets.has(content):
		message_text = message_presets[content]
	else:
		message_text = content	
	
	for replacement in replacements.keys():
		message_text = message_text.replace(replacement, replacements[replacement])

	if message_types.has(type):	
		message_type = message_types[type]
	else:
		message_type = message_types[message_types.keys()[0]]
		
	var message = {
	"time": Time.get_ticks_msec(),
	"message": message_text,
	"type": message_type,	
	}
	
	return message	
	
func build_objectives():
	for objective in _engine.objectives.filter(func(o): return o.player == _engine.PLAYER):
		if is_instance_valid(objective.node):
			if objective.status != objective.node.status:
				objective.node.update_status(objective.status)				
		else:
			var obj = objective_scene.instantiate()
			obj.content = objective.content
			obj.type = objective.type
			obj.status = objective.status
			objective_holder.add_child(obj)
			_engine.objectives[_engine.objectives.find(objective)].node = obj			
				
func update_build_options(force_refresh: bool = false):
	var selected_builders = _engine.units.filter(func(u): return u.player == _engine.PLAYER and u.selected == true and u.is_builder() == true)
	if selected_builders.size() > 0:
		construct_build_options(selected_builders[0], force_refresh)
	else:
		construct_build_options(null, force_refresh)
	
func construct_build_options(builder, force_refresh: bool = false):
	if builder == null:
		$GameUI/SidebarUI/HBoxContainer/VBoxContainer/HBoxContainer/VBoxContainer.hide()
	else:	
		if display_build_options_for != builder or force_refresh == true:
			for old_button in get_tree().get_nodes_in_group("production_menu_buttons"):
				old_button.queue_free()
			$GameUI/SidebarUI/HBoxContainer/VBoxContainer/HBoxContainer/VBoxContainer.show()
			$GameUI/SidebarUI/HBoxContainer/VBoxContainer/HBoxContainer/VBoxContainer/RichTextLabel.text = builder.stats.name
			for production_option in builder.stats.production_options:
				# Instantiate our button scene
				var button = load("res://menu_button.tscn").instantiate()				
				# Add it to the node tree to ensure the _ready fires
				$GameUI/SidebarUI/HBoxContainer/VBoxContainer/HBoxContainer/VBoxContainer/GridContainer.add_child(button)
				# Initalise our own configuration
				button.init(builder, production_option)
				button.custom_minimum_size.y = $GameUI/SidebarUI/HBoxContainer/VBoxContainer/HBoxContainer/VBoxContainer/GridContainer.size.x / $GameUI/SidebarUI/HBoxContainer/VBoxContainer/HBoxContainer/VBoxContainer/GridContainer.columns
				if (
					builder.is_complete() 
					and _engine.globals_get(builder.player, "money") != null 
					and _engine.get_unit_stats(production_option).production_cost <= _engine.globals_get(builder.player, "money")
					and _engine.player_number_outstanding_requirements(builder.player, production_option).size() == 0
				):
					button.disabled = false
				else:
					button.disabled = true
					
				if _engine.get_unit_stats(production_option).has("tooltip"):
					button.tooltip_text = _engine.get_unit_stats(production_option).tooltip
					
				# Bind the signal
				button.connect("gui_input", Callable(self, "_on_production_button_input").bind(button))
				# Check if this production unit is already producing this item
				var produces = builder.production_queue.filter(func(q): return q.shortname == production_option)
				if produces.size() > 0:
					produces[0].button = button
				button.production_queue_amount = produces.size()	
				
			display_build_options_for = builder
		else:	
			$GameUI/SidebarUI/HBoxContainer/VBoxContainer/HBoxContainer/VBoxContainer.show()
		
	
func update_cursor():
	var camera := get_viewport().get_camera_2d()
	var mouse_position = camera.get_global_mouse_position()
	var mouse_node = _engine.get_node_at_mouse(mouse_position)

	if is_mouse_over_ui():
		specify_mouse_cursor("default") 
	else:	
		if _engine.units.filter(func(u): return u.player == _engine.PLAYER and u.selected == true).size() > 0:
			var builder_units_selected = _engine.units.filter(func(u): return u.player == _engine.PLAYER and u.selected == true and u.stats.types.has("builder"))
			if mouse_node != null and mouse_node.is_complete() == false and builder_units_selected.size() > 0:
				specify_mouse_cursor("repair")
			elif mouse_node != null and mouse_node.player != _engine.PLAYER:
				specify_mouse_cursor("attack")
			elif mouse_node != null and mouse_node.player == _engine.PLAYER:
				specify_mouse_cursor("select")
			else:
				specify_mouse_cursor("move")	
		else:
			if mouse_node != null and mouse_node.player == _engine.PLAYER:
				specify_mouse_cursor("select") 		
			else:
				specify_mouse_cursor("default")
				
func is_mouse_over_ui() -> bool:
	var hovered = get_viewport().gui_get_hovered_control()
	if hovered == null:
		return false
	var interface_game_ui = get_tree().get_nodes_in_group("nodes_interface_game")
	if interface_game_ui.size() == 0:
		return false
	return interface_game_ui[0].is_ancestor_of(hovered)
	
func specify_mouse_cursor(mode: String):
	var tex
	if current_cursor != mode:
		current_cursor = mode
		if valid_cursors.has(mode):
			if mode == "move":
				tex  = load("res://cursors/default_move.png")
			elif mode == "attack":
				tex  = load("res://cursors/default_attack.png")
			elif mode == "select":
				tex  = load("res://cursors/default_select.png")
			elif mode == "repair":
				tex  = load("res://cursors/repair.png")
				
			if mode == "build":
				Input.set_mouse_mode(Input.MOUSE_MODE_MAX)
			else:
				Input.set_custom_mouse_cursor(tex, Input.CURSOR_ARROW, Vector2(16, 16))
		else:
			Input.set_custom_mouse_cursor(null)	
						
func _input(event):
	if Input.is_action_just_pressed("hard_cancel"):
		var selected_units = _engine.units.filter(func(u): return u.player == _engine.PLAYER and u.selected == true)
		if selected_units.size() == 0:
			if get_tree().paused == true:
				_root.unpause()
			else:
				_root.pause()
		else:
			for deselect_unit in _engine.units.filter(func(u): return u.player == _engine.PLAYER and u.selected):
				deselect_unit.selected = false	
		if placement_mode == true:
			clear_placement()					
			
		get_viewport().set_input_as_handled()
		
	if placement_mode == true and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed():
		get_viewport().set_input_as_handled()			
		
	if placement_mode == true and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_released():		
		if placement_blocked == false:		
			var camera := get_viewport().get_camera_2d()
			var mouse_pos = camera.get_global_mouse_position()
			_engine.stamp_blueprint(placement_unit_shortname, placement_unit_constructor, placement_position, placement_sprite.duplicate())
			placement_mode = false
			placement_unit_shortname = null
			placement_unit_constructor = null
			placement_position = Vector2(0,0)
			_map.remove_child(placement_sprite)
			placement_sprite = null
			get_viewport().set_input_as_handled()
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			$ErrorEffect.play()
			get_viewport().set_input_as_handled()
	elif placement_mode == true and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.is_released():
		clear_placement()
		get_viewport().set_input_as_handled()
		
func _on_production_button_input(event, button):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_released():
		if button.production_unit.is_complete():
			var outstanding_requirements = _engine.player_number_outstanding_requirements(button.production_unit.player, button.production_choice)
			if outstanding_requirements.size() == 0:
				if _engine.unit_catelogue[button.production_choice].types.has("structure"):				
					start_build_template(button.production_choice, button.production_unit)
				else:	
					button.production_unit.build_queue_item_add(button.production_choice, button)
					_engine.play_sound("building")
			else:
				$ErrorEffect.play()
				var requirement_string = ""
				var key = 0
				var last_key = outstanding_requirements.size() - 1
				for outstanding_requirement in outstanding_requirements:
					requirement_string += _engine.unit_catelogue[outstanding_requirement].name
					if key != last_key:
						requirement_string += ", "
					key += 1
					
				post_message(craft_message("UNMET_REQUIREMENTS", "error", {"___MISSING___": requirement_string}))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.is_released():
		if _engine.unit_catelogue[button.production_choice].types.has("structure"):
			pass
		else:
			button.production_unit.build_queue_item_remove(button.production_choice)
		
func update_funds_display(actual_funds: int):
	displayed_funds = actual_funds
	money_label.text = "[center]$%d[/center]" % displayed_funds
	#if actual_funds > displayed_funds:
		#trigger_sound()
	#tween.kill()  # Cancel any running tween
	#tween = create_tween()
	#
	#tween.tween_method(
		#func(v): 
			#displayed_funds = int(v)
			#money_label.text = "[center]$%d[/center]" % displayed_funds,
		#displayed_funds,
		#actual_funds,
		#1  # duration in seconds
	#)
	
func trigger_sound():
	# If fading, stop fade and restore volume
	if is_fading:
		fade_tween.kill()
		$IncomeEffect.volume_db = -10
		is_fading = false

	# Play or continue the sound
	if not $IncomeEffect.playing:
		$IncomeEffect.volume_db = -10  # Reset to normal volume
		$IncomeEffect.play()

	# Restart the 1s timer
	sound_timer.start()
	
func _on_sound_timeout():
	is_fading = true
	fade_tween = create_tween()
	fade_tween.tween_property($IncomeEffect, "volume_db", -80, 0.5)
	await fade_tween.finished
	$IncomeEffect.stop()
	is_fading = false	
	
func update_minimap():
	var screen_size = get_viewport().get_visible_rect().size / _root.get_node("Camera2D").zoom
	_engine.get_node("MapSubViewport/VisionMarker").size = screen_size
	_engine.get_node("MapSubViewport/VisionMarker").position = _root.get_node("Camera2D").global_position - (screen_size / 2)


func _on_texture_rect_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:		
		var minimap_size = $GameUI/SidebarUI/HBoxContainer/VBoxContainer/Control/TextureRect.size
		var minimap_viewport = _engine.get_node("MapSubViewport")
		var click_position = event.position
		var playable_area = _map.playable_area
		var destination_point = ((playable_area / minimap_size) * click_position) - (playable_area / 2)
		destination_point *= 0.8 # Size difference correction offset
		_root.get_node("Camera2D").position = destination_point
		
func start_build_template(unit_shortname, unit_construction):
	if _engine.globals_get(unit_construction.player, "money") != null and _engine.get_unit_stats(unit_shortname).production_cost <= _engine.globals_get(unit_construction.player, "money"):
		if unit_construction.related_template != null:
			unit_construction.remove_child(unit_construction.related_template)
			unit_construction.related_template.queue_free()
		placement_mode = true
		placement_unit_shortname = unit_shortname
		placement_unit_constructor = unit_construction
		placement_sprite = null
	else:
		post_message(craft_message("NOT_ENOUGH_FUNDS", "error"))
		$ErrorEffect.play()
	
func draw_placement():
	if placement_mode == true:
		var placement_unit_data = _engine.unit_catelogue[placement_unit_shortname]
		
		if placement_sprite == null:
			placement_sprite = Sprite2D.new()
			placement_sprite.texture = placement_unit_data.spriteframe.duplicate()
			var texture_size = placement_sprite.texture.get_size()
			var dimension_scale = texture_size.x / texture_size.y
			var requested_size = Vector2(placement_unit_data.size, placement_unit_data.size / dimension_scale)
			placement_sprite.scale =  requested_size / texture_size
			placement_sprite.modulate = Color(0, 1, 0, 0.5)
			placement_sprite.z_index = 6
			_map.add_child(placement_sprite)
		
		var mouse_pos = get_viewport().get_camera_2d().get_global_mouse_position()
		placement_position = _map.tile_get_origin_coords(mouse_pos)
		var sprite_size = placement_sprite.texture.get_size() * placement_sprite.scale		
		placement_sprite.global_position = placement_position
		
		if _map.get_nodes_within(placement_position, sprite_size).size() > 0:
			placement_blocked = true
			placement_sprite.modulate = Color(1, 0, 0, 0.5)
		else:
			placement_blocked = false
			placement_sprite.modulate = Color(0, 1, 0, 0.5)
			
		if placement_unit_shortname == "pumpjack":	
			var adjacent_tiles = _map.get_tiles_adjacent(placement_position)
			var on_oil = false
			for adjacent_tile in adjacent_tiles:
				if _map.oil_tiles.filter(func(t): return t.cell == adjacent_tile).size() > 0:					
					on_oil = true		
			if on_oil == false:
				placement_blocked = true
				placement_sprite.modulate = Color(1, 0, 0, 0.5)	
			
func clear_placement():
	placement_mode = false
	placement_unit_shortname = null
	placement_unit_constructor = null
	_map.remove_child(placement_sprite)
	placement_sprite = null
	get_viewport().set_input_as_handled()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _on_message_ui_mouse_entered() -> void:
	message_holder.hide()
	message_history_holder.show()


func _on_message_ui_mouse_exited() -> void:
	message_holder.show()
	message_history_holder.hide()


func _on_objective_update_timer_timeout() -> void:	
	build_objectives()

func draw_destination_marker(unit):	
	if unit.movement_destinations.size() > 0 or unit.rally_point != null:
		# We should show a marker. Do we have one?
		if destination_markers.has(unit) == false:
			# Make one and store it
			var copy = _map.get_node("DestinationMarker").duplicate()
			if unit.rally_point != null:
				copy.global_position = unit.rally_point
			else:	
				copy.global_position = unit.movement_destinations.front()
			_map.add_child(copy)
			destination_markers[unit] = copy
		else:
			if unit.rally_point != null:
				destination_markers[unit].global_position = unit.rally_point				
			else:	
				destination_markers[unit].global_position = unit.movement_destinations.front()
				
			destination_markers[unit].get_node("Line").points = [destination_markers[unit].get_node("Line").to_local(unit.global_position), destination_markers[unit].get_node("Line").to_local(destination_markers[unit].global_position)]	
				
			if destination_markers[unit].visible == false:	
				destination_markers[unit].visible = true
	else:
		#Do we have a marker?
		if destination_markers.has(unit) == true:
			if is_instance_valid(destination_markers[unit]):
				destination_markers[unit].queue_free()
			destination_markers.erase(unit)
			
func hide_destination_marker(unit):
	if destination_markers.has(unit) == true:
		if destination_markers[unit].visible == true:	
				destination_markers[unit].visible = false
				
func update_music_player():
	if _root.audio_player.playing == true:
		if _root.audio_player.stream_paused == true:
			music_ui.get_node("Buttons/Play").text = "Resume"
		else:
			music_ui.get_node("Buttons/Play").text = "Pause"	
	else:
		music_ui.get_node("Buttons/Play").text = "Play"
	
	if _root.audio_player.playing == true:
		music_ui.get_node("Buttons/Stop").disabled
		
	music_ui.get_node("VBoxContainer/Label").text = _root.get_current_track_name()
	music_ui.get_node("VBoxContainer/ProgressBar").value = int(_root.audio_player.get_playback_position())
	music_ui.get_node("VBoxContainer/ProgressBar").max_value = int(_root.audio_player.stream.get_length())
