extends RichTextLabel
var content := {}
var duration := 0.0
var prepend = "[font_size=12]"
var append = "[/font_size]"


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	
	if duration > 0.0:
		$Timer.start(duration)
	text = prepend + content.message + append


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_timer_timeout() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(self.queue_free)
