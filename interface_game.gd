extends CanvasLayer
var _root
var _engine
var _map
var current_cursor
var valid_cursors = ["move", "attack", "select"]
var display_build_options_for = null
@onready var tween := create_tween()
@onready var money_label := $GameUI/SidebarUI/HBoxContainer/VBoxContainer/RichTextLabel
var displayed_funds := 0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	add_to_group("nodes_interface_game")
	_root = get_tree().get_nodes_in_group("nodes_root")[0]
	_engine = get_tree().get_nodes_in_group("nodes_engine")[0]
	_map = get_tree().get_nodes_in_group("nodes_map")[0]
	
	$GameUI/SidebarUI/HBoxContainer/VBoxContainer/Control/MinimapRect.texture = _engine.get_node("MapSubViewport").get_texture()
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	update_cursor()
	update_minimap()
	update_build_options(false)
	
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
				if _engine.globals_get(builder.player, "money") != null and _engine.get_unit_stats(production_option).production_cost <= _engine.globals_get(builder.player, "money"):
					button.disabled = false
				else:
					button.disabled = true	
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
			if mouse_node != null and mouse_node.player != _engine.PLAYER:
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
			
		get_viewport().set_input_as_handled()
		
func _on_production_button_input(event, button):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_released():
		button.production_unit.build_queue_item_add(button.production_choice, button)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.is_released():
		button.production_unit.build_queue_item_remove(button.production_choice)
		
func update_funds_display(actual_funds: int):
	tween.kill()  # Cancel any running tween
	tween = create_tween()
	
	tween.tween_method(
		func(v): 
			displayed_funds = int(v)
			money_label.text = "[center]$%d[/center]" % displayed_funds,
		displayed_funds,
		actual_funds,
		1  # duration in seconds
	)
	
func update_minimap():
	var screen_size = get_viewport().get_visible_rect().size / _root.get_node("Camera2D").zoom
	_engine.get_node("MapSubViewport/VisionMarker").size = screen_size
	_engine.get_node("MapSubViewport/VisionMarker").position = _root.get_node("Camera2D").global_position - (screen_size / 2)
