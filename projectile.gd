extends Area2D

@export var speed := 400
@export var damage := 10
@export var hit_effect_scene: PackedScene  # Assign in the Inspector
@export var explosion_effect_scene: PackedScene
var shooter
var effect
var direction := Vector2.ZERO
var effects = {"mg": null, "cannon": null, "rocket": null}

func _ready():
	connect("area_entered", _on_area_entered)
	effects.mg = preload("res://effects/bullet.png")
	effects.cannon = preload("res://effects/shell.png")
	effects.rocket = preload("res://effects/rocket.png")
	
	await get_tree().create_timer(2.2).timeout
	queue_free()	
	
	

func _physics_process(delta):
	position += direction * speed * delta

func _on_area_entered(area):
	if area.name == "BodyCollision":
		var recipient = area.get_owner()
		if recipient and recipient.is_in_group("entities_unit") and area != self.get_parent() and is_instance_valid(shooter) and is_instance_valid(recipient) and shooter != recipient and shooter.player != recipient.player:
			# Optionally call a method like `area.take_damage(damage)`
			if recipient.is_dead == false:
				var effect_scene
				if effect == "mg":
					effect_scene = hit_effect_scene.instantiate()
				else:
					effect_scene = explosion_effect_scene.instantiate()
				get_tree().current_scene.add_child(effect_scene)
				# Halfway between the hit collision and the unit center
				var hit_effect_position = (global_position + recipient.global_position) / 2
				# Random offset for better asthetics
				hit_effect_position += Vector2(randf_range(-5, 5), randf_range(-5, 5))
				# Assign the position
				effect_scene.global_position = hit_effect_position
				recipient.take_damage(damage, shooter)
				queue_free()

# Optional method to configure the projectile
func fire(from: Vector2, to: Vector2):
	$Sprite2D.texture = effects[effect]
	position = from
	direction = (to - from).normalized()
	look_at(to)
