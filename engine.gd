class_name GameEngine
extends Node2D
var game_map
var units = []
const PLAYER = 1


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	add_to_group("nodes_engine")
	game_map = load("res://map.tscn").instantiate()
	add_child(game_map)
	
	spawn_unit()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if Time.get_ticks_msec() > 7000 and units.size() < 2:
		spawn_unit()
	pass
	
func spawn_unit():
	var unit_scene = load("res://unit.tscn")
	var unit_instance = unit_scene.instantiate()
	game_map.add_child(unit_instance)

	units.push_front(unit_instance)
	unit_instance.ref = Time.get_ticks_usec()
	unit_instance.set_size(unit_instance.stats.size)
		
func _input(event):
	var camera := get_viewport().get_camera_2d()
	var click_pos = camera.get_global_mouse_position()	
	
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var node = get_node_at_mouse(click_pos)
		if node != null and node.get_parent().is_in_group("entities_unit"):
			var clicked_unit = node.get_parent()
			if clicked_unit.player == PLAYER:
				if Input.is_key_pressed(KEY_SHIFT):
					if clicked_unit.selected == true:
						clicked_unit.selected = false
					else:
						clicked_unit.selected = true	
				else:	
					for deselect_unit in units.filter(func(u): return u.selected):
						deselect_unit.selected = false
					clicked_unit.selected = true
					clicked_unit.play_sound("selected")
				get_viewport().set_input_as_handled()
			else:
				#attack
				pass	
		
func get_node_at_mouse(mouse_pos: Vector2) -> Node2D:
	var space_state = get_world_2d().direct_space_state
	var query := PhysicsPointQueryParameters2D.new()
	query.position = mouse_pos
	query.collide_with_bodies = true
	query.collide_with_areas = true
	query.collision_mask = 0x00000001

	var result = get_world_2d().direct_space_state.intersect_point(query, 1)

	if result.size() > 0:
		return result[0].get("collider")  # The actual node
	return null		
