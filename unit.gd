extends Node2D
var movement_destinations = [Vector2(300,300), Vector2(300,-300), Vector2(-300,-300), Vector2(-300,300),Vector2(300,300), Vector2(300,-300), Vector2(-300,-300), Vector2(-300,300)]
@export var movement_turn_rate := 3
@export var movement_speed := 100

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	add_to_group("entities_unit")


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
	
func _physics_process(delta: float) -> void:
	move_unit(delta)	
	
func set_size(requested_size: int):
	var texture_size = $BodySprite.sprite_frames.get_frame_texture("face_south", 0).get_size()
	var dimension_scale = texture_size.x / texture_size.y
	var required_scale = Vector2(requested_size, requested_size / dimension_scale)
	$BodySprite.scale = required_scale / texture_size
	$BodyCollision/CollisionShape2D.shape.size = required_scale / dimension_scale
	
func update_facing():	
	var degrees = fposmod(rad_to_deg(rotation), 360)
	var inverted_deg = 360 - degrees
	var deg = fposmod(degrees + 90, 360)

	var animation_frame
	$BodySprite.rotation_degrees = inverted_deg
	if deg >= 337.5 or deg < 22.5:
		animation_frame = "face_north"
	elif deg >= 22.5 and deg < 67.5:
		animation_frame = "face_northeast"
	elif deg >= 67.5 and deg < 112.5:
		animation_frame = "face_east"
	elif deg >= 112.5 and deg < 157.5:
		animation_frame = "face_southeast"
	elif deg >= 157.5 and deg < 202.5:
		animation_frame = "face_south"
	elif deg >= 202.5 and deg < 247.5:
		animation_frame = "face_southwest"
	elif deg >= 247.5 and deg < 292.5:
		animation_frame =  "face_west"
	elif deg >= 292.5 and deg < 337.5:
		animation_frame = "face_northwest"
		
	if $BodySprite.animation != animation_frame:
		$BodySprite.play(animation_frame)
		
func move_unit(delta: float) -> void:
	if movement_destinations.size() == 0:
		return
		
	var target_position = movement_destinations[0]
	var to_target = target_position - global_position
	var desired_angle = to_target.angle()	
	var angle_diff = wrapf(desired_angle - rotation, -PI, PI)
	var max_turn = movement_turn_rate * delta
	rotation += clamp(angle_diff, -max_turn, max_turn)
	var move_dir = Vector2.RIGHT.rotated(rotation)
	var velocity = move_dir * movement_speed	
	global_position += velocity * delta
	update_facing()
	if global_position.distance_to(target_position) < 5:
		movement_destinations.pop_front()
