extends CanvasLayer


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	visible = false

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func start():
	show()
	var tween := create_tween()	
	tween.tween_property($Control/VBoxContainer/HBoxContainer/MenuPanel/HBoxContainer/HBoxContainer2/ProgressBar, "value", 100.0, 2)
	$VideoStreamPlayer.play()
	
func stop():	
	$VideoStreamPlayer.stop()
	hide()
