extends Node3D
const TOTAL_DIRECTIONS := 8
const ROTATION_STEP := 45 # degrees

var current_index := 0

# Called when the node enters the scene tree for the first time.
func _ready():
	await get_tree().process_frame # Let the scene render
	_capture_next()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _capture_next():
	if current_index >= TOTAL_DIRECTIONS:
		print("Done capturing all directions.")
		return
	
	# Wait one frame before capturing
	await get_tree().process_frame
	
	# Capture screenshot
	var img := get_viewport().get_texture().get_image()
	var filename := "res://models/caps/model_%d.png" % current_index
	img.save_png(filename)
	print("Saved: ", filename)

	# Rotate the model (this node)
	$Sketchfab_Scene.rotate_y(deg_to_rad(ROTATION_STEP))
	current_index += 1
	
	# Call this again after a frame to capture the next rotation
	await get_tree().process_frame
	_capture_next()
