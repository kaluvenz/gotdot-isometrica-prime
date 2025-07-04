extends Unit
var bodies = ["SoldierOne", "SoldierTwo", "SoldierThree", "SoldierFour", "SoldierFive"]

func _ready():
	super._ready()

func initiate_body():
	compass_points = [
	{"from": 315, "to": 45, "midpoint": 0, "animation": "north"},
	{"from": 45, "to": 135, "midpoint": 0, "animation": "east"},
	{"from": 135, "to": 225, "midpoint": 0, "animation": "south"},
	{"from": 225, "to": 315, "midpoint": 0, "animation": "west"},
	]
	var actual_size = $BodyCollision/CollisionShape2D.shape.extents * 2
	var required_scale = actual_size / stats.size
	scale = required_scale
	
func set_anims(type = "walk", play = true, soldier = null):
	var degrees = fposmod(rad_to_deg(rotation), 360)
	var inverted_deg = 360 - degrees
	var deg = fposmod(degrees + 90, 360)
	var animation_prefix = type + "_"
	var animation_name = ""
	
	for point in compass_points:
		if point.from > point.to:
			if deg >= point.from or deg < point.to:
				animation_name = animation_prefix+point.animation
				break
		else:
			if deg >= point.from and deg < point.to:
				animation_name = animation_prefix+point.animation
				break	
	
	for body in bodies:	
		var animated_soldier = get_node(body)
		var changed = false
		if animated_soldier.animation != animation_name:
			changed = true
			animated_soldier.animation = animation_name	
			
		if play == true or (changed == true and play != false):
			animated_soldier.play()
		elif play == false:	
			animated_soldier.pause()
	
func update_facing():
	var degrees = fposmod(rad_to_deg(rotation), 360)
	for body in bodies:	
		var animated_soldier = get_node(body)
		animated_soldier.rotation_degrees = 360 - degrees
	set_anims("walk")	
	
func align_turret(delta):
	pass	
	
func sync_turret(delta):
	pass
	
func make_particles(delta):
	pass		

func _on_nav_agent_path_changed() -> void:	
	#print("Nav Agent Path Change", $NavAgent.get_current_navigation_path())
	movement_navigation_points.clear()
	for waypoint in $NavAgent.get_current_navigation_path():
		movement_navigation_points.push_back(waypoint)
	set_anims("walk", true)	

func _on_nav_agent_waypoint_reached(details: Dictionary) -> void:
	#print("Nav Agent Waypoint Reached")	
	if movement_navigation_points.has(details.position):
		var apos = movement_navigation_points.find(details.position)
		movement_navigation_points.pop_at(apos)

func _on_nav_agent_target_reached() -> void:
	#print("Nav Agent Target Reached")
	movement_navigation_points.clear()
	movement_destinations.pop_at(movement_destinations.find($NavAgent.target_position))
	is_moving = false
	set_anims("walk", false)
	
func _on_bump_collision_area_entered(area: Area2D) -> void:
	var impassable = area.get_parent()
	if area.name == "BodyCollision":
		# If we just spawned, we ignore factory collision
		if collision_bypassed_until_exit_from != impassable:
			if not blocked_by.has(impassable):
				#print(ref, " blocked by ", impassable.ref)
				blocked_by.push_back(impassable)
				if blocked_since == null:
					blocked_since = Time.get_ticks_msec()

func _on_bump_collision_area_exited(area: Area2D) -> void:
	var impassable = area.get_parent()
	if area.name == "BodyCollision":
		# If we exited the factory colission, we can now collide with it
		if collision_bypassed_until_exit_from == impassable:
			collision_bypassed_until_exit_from = null
		if blocked_by.has(impassable):
			#print(ref, " unblocked from ", impassable.ref)
			blocked_by.pop_at(blocked_by.find(impassable))
			if blocked_by.size() == 0:
				blocked_since = null	
				
func conduct_fireplan(weapon, target):
	if Time.get_ticks_msec() / 1000.0 - last_attack_time[weapon.name] >= weapon.reload:
		last_attack_time[weapon.name] = Time.get_ticks_msec() / 1000.0
		get_node("SoundWeapon_"+weapon.name).pitch_scale = randf_range(0.95, 1.05)
		get_node("SoundWeapon_"+weapon.name).play()
		set_anims("shoot", true)
		for i in weapon.volly:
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
				var shot_origin = global_position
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
		var dead_soldier = bodies.pop_back()
		var dead_solider_sprite = get_node(dead_soldier)
		dead_solider_sprite.play("hurt")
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
