extends Node2D
var playable_area


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	add_to_group("nodes_map")
	var tile_size = $Map.tile_set.tile_size
	var used_rect = $Map.get_used_rect()
	playable_area = Vector2(used_rect.size.x * tile_size.x,  used_rect.size.y * tile_size.y)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
