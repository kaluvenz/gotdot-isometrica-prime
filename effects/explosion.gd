extends Node2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	$Flash.one_shot = true
	$Puff.one_shot = true
	$Debris.one_shot = true
	$HitSound.play()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_cpu_particles_2d_finished() -> void:
	pass#queue_free()
	
func fire(pos):
	global_position = pos
	$Flash.emitting = true	
	$Puff.emitting = true	
	$Debris.emitting = true


func _on_hit_sound_finished() -> void:
	queue_free()
