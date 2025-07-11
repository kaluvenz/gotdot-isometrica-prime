extends CanvasLayer


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_button_pressed() -> void:
	var _root = get_tree().get_nodes_in_group("nodes_root")[0];
	_root.play_level(1)


func _on_close_button_pressed() -> void:
	$Control/VBoxContainer/HBoxContainer/InstructionPanel.hide()
	$Control/VBoxContainer/HBoxContainer/MenuPanel.show()


func _on_button_info_pressed() -> void:
	$Control/VBoxContainer/HBoxContainer/InstructionPanel.show()
	$Control/VBoxContainer/HBoxContainer/MenuPanel.hide()


func _on_button_2_pressed() -> void:
	var _root = get_tree().get_nodes_in_group("nodes_root")[0];
	_root.play_level(2)
