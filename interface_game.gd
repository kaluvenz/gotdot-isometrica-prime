extends CanvasLayer
var _root
var _engine
var _map
var current_cursor
var valid_cursors = ["move", "attack", "select"]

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
	var interface_game_ui = get_tree().get_nodes_in_group("nodes_interface_game")[0];
	if hovered == null:
		return false
	return interface_game_ui.is_ancestor_of(hovered)
	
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
