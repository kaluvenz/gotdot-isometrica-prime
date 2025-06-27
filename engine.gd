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
	var unit = load("res://unit.tscn").instantiate()
	add_child(unit)
	units.push_front(unit)
	unit.ref = Time.get_ticks_usec()
	unit.set_size(300)	
	unit.get_node("BodyCollision").input_event.connect(_on_unit_clicked.bind(unit))

func _on_unit_clicked(viewport: Node, event: InputEvent, shape_idx: int, unit) -> void:
	if unit.player == PLAYER:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if Input.is_key_pressed(KEY_SHIFT):
				if unit.selected == true:
					unit.selected = false
				else:
					unit.selected = true	
			else:	
				for deselect_unit in units.filter(func(u): return u.selected):
					deselect_unit.selected = false
				unit.selected = true
	else:
		# Attack!
		pass			
