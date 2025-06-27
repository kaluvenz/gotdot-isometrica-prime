extends Node2D
var _root
var _engine
var _map
var ref = "0x00000"
var movement_destinations = [Vector2(300,300), Vector2(300,-300), Vector2(-300,-300), Vector2(-300,300),Vector2(300,300), Vector2(300,-300), Vector2(-300,-300), Vector2(-300,300)]
var player = 1
var stats := {
	"name": "Medium Tank",
	"shortname": "tank_medium",
	"spriteframe": "tank_medium.tres",
	"types": ["combat", "mobile"], # combat, builder, mobile, immobile, production
	"movement_speed": 100,
	"movement_turn_rate": 5,
	"health": 300,
	"weapons": [
		{"arc": 360, "volly": 1, "reload": 2, "damage": 100, "range": 500, "type": "turret", "effect": "cannon"},
		{"arc": 120, "volly": 6, "reload": 3, "damage": 20, "range": 500, "type": "hull", "effect": "mg"}
	],
	"sounds_selected": [],
	"sounds_affirmative": [],
	"sounds_move": [],
	"sounds_arrived": [],
	"sounds_died": [],
	"production_cost": [],
	"production_time": [],
}
var turret_rotation_speed = 3
var health := 100.0
var progress := 0.0
var is_moving := false
var velocity
var selected := false
var statuses := []
var target_current = null

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	add_to_group("entities_unit")
	_root = get_tree().get_nodes_in_group("nodes_root")[0]
	_engine = get_tree().get_nodes_in_group("nodes_engine")[0]
	_map = get_tree().get_nodes_in_group("nodes_map")[0]


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	update_hud(delta)
	no_orders(delta)
	
func _physics_process(delta: float) -> void:
	move_unit(delta)
	align_turret(delta)
	sync_turret(delta)
	make_particles(delta)

		
	
	
func set_size(requested_size: int):
	var texture_size = $BodySprite.sprite_frames.get_frame_texture("face_south", 0).get_size()
	var dimension_scale = texture_size.x / texture_size.y
	var required_scale = Vector2(requested_size, requested_size / dimension_scale)
	$BodySprite.scale = required_scale / texture_size
	$ShadowSprite.scale = required_scale / texture_size
	$BodyCollision/CollisionShape2D.shape.size = required_scale / dimension_scale
	
func update_facing():	
	var degrees = fposmod(rad_to_deg(rotation), 360)
	var inverted_deg = 360 - degrees
	var deg = fposmod(degrees + 90, 360)	

	var animation_frame
	$BodySprite.rotation_degrees = inverted_deg
	$ShadowSprite.rotation_degrees = inverted_deg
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
		$BodySprite.animation = animation_frame
		
	if $ShadowSprite.animation != animation_frame:
		$ShadowSprite.animation = animation_frame
				
func move_unit(delta: float) -> void:
	if movement_destinations.size() == 0:
		is_moving = false
		return
	else:
		is_moving = true	
		
	var target_position = movement_destinations[0]
	var to_target = target_position - global_position
	var desired_angle = to_target.angle()	
	var angle_diff = wrapf(desired_angle - rotation, -PI, PI)
	var max_turn = stats.movement_turn_rate * delta
	rotation += clamp(angle_diff, -max_turn, max_turn)
	var move_dir = Vector2.RIGHT.rotated(rotation)
	velocity = move_dir * stats.movement_speed	
	global_position += velocity * delta
	update_facing()
	if global_position.distance_to(target_position) < 5:
		movement_destinations.pop_front()
		
func sync_turret(delta):
	var turret_facing = rad_to_deg($TurretRay.global_rotation)
	var actual_turret_facing = fposmod(turret_facing + 90, 360)
	var animation_frame
	
	if actual_turret_facing >= 337.5 or actual_turret_facing < 22.5:
		animation_frame = 3
	elif actual_turret_facing >= 22.5 and actual_turret_facing < 67.5:
		animation_frame = 4
	elif actual_turret_facing >= 67.5 and actual_turret_facing < 112.5:
		animation_frame = 5
	elif actual_turret_facing >= 112.5 and actual_turret_facing < 157.5:
		animation_frame = 6
	elif actual_turret_facing >= 157.5 and actual_turret_facing < 202.5:
		animation_frame = 7
	elif actual_turret_facing >= 202.5 and actual_turret_facing < 247.5:
		animation_frame = 0
	elif actual_turret_facing >= 247.5 and actual_turret_facing < 292.5:
		animation_frame =  1
	elif actual_turret_facing >= 292.5 and actual_turret_facing < 337.5:
		animation_frame = 2
	
	$BodySprite.frame = animation_frame
	$ShadowSprite.frame = animation_frame
	
func make_particles(delta):
	if is_moving:
		var t = Engine.get_physics_frames() / 10
		$BodySprite.position.y = sin(t) * 1.5
		$ShadowSprite.position.y = sin(t) * 1.5
		$DustParticles.emitting = velocity.length() > 0.1
	else:
		$BodySprite.position.y = 0
		$DustParticles.emitting = false
		
func update_hud(delta):
	$HudNode.rotation_degrees = 360 - rotation_degrees
	$HudNode/Control/HBoxContainer/VBoxContainer/Health.value = health / stats.health * 100
	if progress > 0:
		$HudNode/Control/HBoxContainer/VBoxContainer/Progress.show()
		$HudNode/Control/HBoxContainer/VBoxContainer/Progress.value = progress
	else:
		$HudNode/Control/HBoxContainer/VBoxContainer/Progress.hide()	
		
	if statuses.size() > 0:
		$HudNode/Control/HBoxContainer/Indicator.show()
	else:
		$HudNode/Control/HBoxContainer/Indicator.hide()
		
	if selected:
		$HudNode/SelectedSprite.show()
	else:
		$HudNode/SelectedSprite.hide()
		
	if health < stats.health or selected:
		$HudNode/Control/HBoxContainer/VBoxContainer/Health.show()
	else:
		$HudNode/Control/HBoxContainer/VBoxContainer/Health.hide()	
		
func align_turret(delta):
	var desired_angle
	if target_current == null:
		desired_angle = rotation
	else:
		var to_target = target_current.global_position - $TurretRay.global_position
		desired_angle = to_target.angle()
	
	var current_angle = $TurretRay.global_rotation
	var angle_diff = wrapf(desired_angle - current_angle, -PI, PI)

	var max_turn = turret_rotation_speed * delta
	$TurretRay.global_rotation += clamp(angle_diff, -max_turn, max_turn)
	
func no_orders(delta):
	var targets = _engine.units.filter(func(u): return u != self)
	if targets.size() > 0:
		target_current = targets[0]
