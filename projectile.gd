extends Area2D

@export var speed := 400
@export var damage := 10
@export var hit_effect_scene: PackedScene  # Assign in the Inspector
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
	var recipient = area.get_owner()
	#if recipient and recipient.is_in_group("Units") and area != self.get_parent() and recipient != shooter:
	if recipient and recipient.is_in_group("Units") and area != self.get_parent() and is_instance_valid(shooter) and is_instance_valid(recipient) and shooter.player != recipient.player:
		# Optionally call a method like `area.take_damage(damage)`
		if recipient.dead == false:
			if hit_effect_scene:
				var hit_effect = hit_effect_scene.instantiate()
				get_tree().current_scene.add_child(hit_effect)
				hit_effect.global_position = global_position		
			recipient.take_damage(damage, shooter)
			queue_free()

# Optional method to configure the projectile
func fire(from: Vector2, to: Vector2):
	$Sprite2D.texture = effects[effect]
	position = from
	direction = (to - from).normalized()
	look_at(to)
