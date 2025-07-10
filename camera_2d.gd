extends Camera2D

var zoom_levels = [
	Vector2(1.4, 1.4),
	Vector2(1, 1),
	Vector2(0.8, 0.8),
	Vector2(0.7, 0.7),
	Vector2(0.6, 0.6),
	Vector2(0.5, 0.5),
	Vector2(0.4, 0.4),
]
@export var edge_scroll_margin := 32      # Distance from screen edge (pixels)
@export var edge_scroll_speed := 800.0    # Pixels per second
var current_zoom = 1
var pan_speed := 1200  # pixels per second
var nodes_root = null
var nodes_engine = null
var nodes_map = null
var nodes_interface_game = null
var focused := true
var unfocus_timer = null

# Called when the node enters the scene tree for the first time.
func _ready() -> void:	
	unfocus_timer = Timer.new()
	unfocus_timer.one_shot = true
	unfocus_timer.wait_time = 1.0
	add_child(unfocus_timer)
	unfocus_timer.timeout.connect(_on_unfocus_timeout)
	

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	
	if get_tree().get_nodes_in_group("nodes_root").size() > 0:
		nodes_root = get_tree().get_nodes_in_group("nodes_root")[0];
	else:
		nodes_root = null		
	
	if get_tree().get_nodes_in_group("nodes_map").size() > 0:
		nodes_map = get_tree().get_nodes_in_group("nodes_map")[0];
	else:
		nodes_map = null	
				
	if get_tree().get_nodes_in_group("nodes_engine").size() > 0:
		nodes_engine = get_tree().get_nodes_in_group("nodes_engine")[0];
	else:
		nodes_engine = null			
	
	if get_tree().get_nodes_in_group("nodes_interface_game").size() > 0:
		nodes_interface_game = get_tree().get_nodes_in_group("nodes_interface_game")[0];
	else:
		nodes_interface_game = null		
	
	var mouse_pos = get_global_mouse_position()
	var window_size = get_viewport().get_visible_rect().size

	if nodes_engine != null and nodes_map != null and nodes_engine.engine_loaded == true:
		if focused == true:
			move_camera(delta)
	
func move_camera(delta):
	
	var viewport_size = get_viewport().get_visible_rect().size
	var mouse_pos = get_viewport().get_mouse_position()
	var movement = Vector2.ZERO

	if nodes_interface_game != null and nodes_interface_game.is_mouse_over_ui() == false:
		if mouse_pos.x <= edge_scroll_margin:
			movement.x -= 1
		elif mouse_pos.x >= viewport_size.x - edge_scroll_margin:
			movement.x += 1

		if mouse_pos.y <= edge_scroll_margin:
			movement.y -= 1
		elif mouse_pos.y >= viewport_size.y - edge_scroll_margin:
			movement.y += 1

		if movement != Vector2.ZERO:
			position += movement.normalized() * edge_scroll_speed / zoom.x * delta	
	
	var input_vector = Vector2.ZERO
	if Input.is_action_pressed("ui_right"):
		input_vector.x += 2
	if Input.is_action_pressed("ui_left"):
		input_vector.x -= 2
	if Input.is_action_pressed("ui_down"):
		input_vector.y += 2
	if Input.is_action_pressed("ui_up"):
		input_vector.y -= 2

	input_vector = input_vector.normalized()
	position += input_vector * pan_speed * delta
	
	var screen_size = get_viewport().get_visible_rect().size / zoom
	
	position.x = clamp(position.x,
		-nodes_map.playable_area.x / 2 + screen_size.x / 2,
		 nodes_map.playable_area.x / 2 - screen_size.x / 2)

	position.y = clamp(position.y,
		-nodes_map.playable_area.y / 2 + screen_size.y / 2,
		 nodes_map.playable_area.y / 2 - screen_size.y / 2)
	
func _unhandled_input(event):
	if nodes_map != null:
		if event is InputEventMouseButton:
			if event.pressed and (event.button_index == MOUSE_BUTTON_WHEEL_DOWN or event.button_index == MOUSE_BUTTON_WHEEL_UP) :
				if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
					current_zoom += 1			
				elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
					current_zoom -= 1
				
				var mouse_world_pos := get_global_mouse_position()
					
				current_zoom = clamp(current_zoom, 0, zoom_levels.size() - 1)			
				zoom = zoom_levels[current_zoom]
				
				
				var new_mouse_world_pos := get_global_mouse_position()
				var offset := new_mouse_world_pos - mouse_world_pos
				position -= offset
				
func _notification(notification):
	
	if unfocus_timer != null:
		match notification:
			NOTIFICATION_WM_MOUSE_EXIT:
				unfocus_timer.start()
			NOTIFICATION_WM_MOUSE_ENTER:
				if unfocus_timer.is_stopped() == false:
					unfocus_timer.stop()
				focused = true		
			
func _on_unfocus_timeout():
	focused = false			
