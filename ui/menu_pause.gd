extends Control


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_resume_button_pressed() -> void:
	var _root = get_tree().get_nodes_in_group("nodes_root")[0];
	_root.unpause()


func _on_restart_button_pressed() -> void:
	var _root = get_tree().get_nodes_in_group("nodes_root")[0];
	_root.unpause()
	_root.restart()


func _on_quit_button_pressed() -> void:
	var _root = get_tree().get_nodes_in_group("nodes_root")[0];
	_root.unpause()
	_root.quit()
