extends Unit
var bodies = ["Soldiers/SoldierOne", "Soldiers/SoldierTwo", "Soldiers/SoldierThree", "Soldiers/SoldierFour", "Soldiers/SoldierFive"]
var animation_override = []
@export var infantry_sprite_frames := SpriteFrames

func _ready():
	super._ready()

func _process(delta):
	super._process(delta)
	update_animation()

func initiate_body():
	compass_points = [
	{"from": 315, "to": 45, "midpoint": 0, "animation": "north"},
	{"from": 45, "to": 135, "midpoint": 0, "animation": "east"},
	{"from": 135, "to": 225, "midpoint": 0, "animation": "south"},
	{"from": 225, "to": 315, "midpoint": 0, "animation": "west"},
	]
	
	for body in bodies:
		get_node(body).sprite_frames = stats.spriteframe_animated.duplicate()
	
	var actual_size = $BodyCollision/CollisionShape2D.shape.extents * 2
	var x_y_radio = actual_size.x / actual_size.y
	var required_size = Vector2(stats.size, stats.size * x_y_radio)
	var required_scale = stats.size / actual_size.x
	$Soldiers.scale = Vector2(required_scale, required_scale)
	$BodyCollision.scale = Vector2(required_scale, required_scale)
	$BumpCollision.scale = Vector2(required_scale, required_scale)
	$ObstacleDetection/CollisionShape2D.shape.size.y = required_size.y
	$ObstacleDetection/CollisionShape2D.shape.size.x = 2
	$ObstacleDetection/CollisionShape2D.position.x = $BodyCollision/CollisionShape2D.shape.size.x
	$HudNode.scale = required_size / max(actual_size.x, actual_size.y)
	
	var radar_blip_instance = load("res://effects/radar_blip.tscn").instantiate()
	radar_blip_instance.parent_node = self
	_engine.get_node("MapSubViewport/Minimap").add_child(radar_blip_instance)
	
	var shader_material = ShaderMaterial.new()
	shader_material.shader = load("res://enemy_unit.gdshader")
	var stylebox_copy = $HudNode/Control/HBoxContainer/VBoxContainer/Health.get_theme_stylebox("fill").duplicate()
	$HudNode/Control/HBoxContainer/VBoxContainer/Health.add_theme_stylebox_override("fill", stylebox_copy)
	
	if player == 1:
		radar_blip_instance.get_node("RadarIcon").modulate = colour_schemes.green
	elif player == 2:	
		radar_blip_instance.get_node("RadarIcon").modulate = colour_schemes.red
		for body in bodies:
			get_node(body).material = shader_material
			get_node(body).material.set_shader_parameter("tint_color", Color(1,0,0,1))
			get_node(body).material.set_shader_parameter("strength", 0.3)
			$HudNode/Control/HBoxContainer/VBoxContainer/Health.get_theme_stylebox("fill").bg_color = colour_schemes.red
	elif player == 3:
		radar_blip_instance.get_node("RadarIcon").modulate = colour_schemes.red
		for body in bodies:
			get_node(body).material = shader_material
			get_node(body).material.set_shader_parameter("tint_color", Color(0,1,0,1))
			get_node(body).material.set_shader_parameter("strength", 0.3)
			$HudNode/Control/HBoxContainer/VBoxContainer/Health.get_theme_stylebox("fill").bg_color = colour_schemes.green
	elif player == 4:
		radar_blip_instance.get_node("RadarIcon").modulate = colour_schemes.red
		for body in bodies:
			get_node(body).material = shader_material
			get_node(body).material.set_shader_parameter("tint_color", Color(0,0,1,1))
			$HudNode/Control/HBoxContainer/VBoxContainer/Health.get_theme_stylebox("fill").bg_color = colour_schemes.blue
	
func override_animation(animation_name, directional = false, soldiers = []):
	var animation
	if directional == true:
		var deg = fposmod(fposmod(rad_to_deg(rotation), 360) + 90, 360)
		
		for point in compass_points:
			if point.from > point.to:
				if deg >= point.from or deg < point.to:
					animation = animation_name + "_" +point.animation
					break
			else:
				if deg >= point.from and deg < point.to:
					animation = animation_name + "_" +point.animation
					break			
	else:
		animation = animation_name
	if soldiers.size() == 0:
		soldiers = bodies.duplicate()
		
	for body in soldiers:	
		var animated_soldier = get_node(body)
		animated_soldier.play(animation)
		animation_override.push_front(body)
		animated_soldier.animation_finished.connect(on_override_animation_finished.bind(animated_soldier, body, self))
	
func update_animation():
	
	var animation_prefix = ""
	var degrees = fposmod(rad_to_deg(rotation), 360)
	var inverted_deg = 360 - degrees
	var deg = fposmod(degrees + 90, 360)
	var animation_direction = ""
	var animation_frame = 0
	var animation_playing
	
	for point in compass_points:
		if point.from > point.to:
			if deg >= point.from or deg < point.to:
				animation_direction = point.animation
				break
		else:
			if deg >= point.from and deg < point.to:
				animation_direction = point.animation
				break		
		
	if is_moving == true:
		animation_prefix = "walk"
		animation_frame = 0
		animation_playing = true		
	else:
		animation_prefix = "walk"	
		animation_frame = 0
		animation_playing = false
		
	for body in bodies:	
		var animated_soldier = get_node(body)
		if not animation_override.has(body):
			if animated_soldier.animation != animation_prefix + "_" + animation_direction:
				animated_soldier.animation = animation_prefix + "_" + animation_direction
			if animation_playing != animated_soldier.is_playing():
				if animation_playing == true:					
					animated_soldier.play()
				else:
					animated_soldier.pause()
	
func update_facing():
	var degrees = fposmod(rad_to_deg(rotation), 360)
	for body in bodies:	
		var animated_soldier = get_node(body)
		animated_soldier.rotation_degrees = 360 - degrees
	
func align_turret(delta):
	pass	
	
func sync_turret(delta):
	pass
	
func make_particles(delta):
	pass		
				
func conduct_fireplan(weapon, target):
	if Time.get_ticks_msec() / 1000.0 - last_attack_time[weapon.name] >= weapon.reload:
		last_attack_time[weapon.name] = Time.get_ticks_msec() / 1000.0
		get_node("SoundWeapon_"+weapon.name).pitch_scale = randf_range(0.95, 1.05)
		get_node("SoundWeapon_"+weapon.name).play()
		override_animation("shoot", true)
		for i in weapon.volly:
			if i < bodies.size():
				var projectile = projectile_scene.instantiate()
				get_tree().current_scene.add_child(projectile)
				var volly_delay = 0.1
				if weapon.has("volly_delay"):
					volly_delay = weapon.volly_delay
							
				if is_instance_valid(target_current):					
					projectile.shooter = self
					projectile.effect = weapon.effect
					projectile.speed = weapon.speed
					projectile.damage = weapon.damage / weapon.volly
					
					var shot_origin = get_node(bodies.pick_random()).global_position
					if weapon.type == "turret":
						shot_origin = $TurretRay.global_position + $TurretRay.target_position.rotated($TurretRay.global_rotation)
						if  weapon.effect == "cannon":
							var muzzle_flash = muzzle_flash_scene.instantiate()
							_map.add_child(muzzle_flash)
							muzzle_flash.fire(shot_origin)					
					projectile.fire(shot_origin, target_current.global_position)
					await get_tree().create_timer(volly_delay).timeout
				
func take_damage(damage, unit_responsible):
	super.take_damage(damage, unit_responsible)
	if health / stats.health * 100 <= (bodies.size() -1) * 20:
		var dead_soldier = bodies.pop_at(bodies.find(bodies.pick_random()))
		var dead_solider_sprite = get_node(dead_soldier)
		override_animation("hurt", false, [dead_soldier])
		dead_solider_sprite.animation_finished.connect(on_dead_animation_finished.bind(dead_solider_sprite))
		play_sound("died")
				
func on_dead_animation_finished(animator):
	animator.hide()
	if bodies.size() == 0:
		queue_free()
	
func death():
	target_current = null
	is_dead = true
	movement_destinations.clear()
	movement_navigation_points.clear()
	if self in _engine.units:
		_engine.units.erase(self)
		
func on_override_animation_finished(animator, body, node):
	node.animation_override.erase(body)
	animator.animation_finished.disconnect(on_override_animation_finished)
			
