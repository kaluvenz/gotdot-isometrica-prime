extends Node


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func get_node_at_mouse(mouse_pos: Vector2):
	var space_state = get_tree().get_nodes_in_group("nodes_root").front().get_world_2d().direct_space_state
	var query := PhysicsPointQueryParameters2D.new()
	query.position = mouse_pos
	query.collide_with_bodies = true
	query.collide_with_areas = true
	query.collision_mask = 0x00000001

	var result = get_tree().get_nodes_in_group("nodes_root").front().get_world_2d().direct_space_state.intersect_point(query, 32).filter(func(c): return c.get("collider").name == "Body")
	if result.size() > 0:
		return result[0].get("collider").get_parent()  # The actual node
	return null	
	
func remote_position_relative_angle(my_position, my_rotation, remote_position):
	var direction_to_obstacle = (remote_position - my_position).normalized()
	var angle_to_obstacle = direction_to_obstacle.angle()  # In radians

	# Convert to degrees and wrap to 0–360
	var angle_to_obstacle_deg = fposmod(rad_to_deg(angle_to_obstacle), 360)
	var self_rotation_deg = fposmod(rad_to_deg(my_rotation), 360)

	# Compute angle difference also wrapped to 0–360
	var angle_diff_deg = fposmod(angle_to_obstacle_deg - self_rotation_deg + 360, 360)
	return angle_diff_deg	
