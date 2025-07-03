extends Node3D
const TOTAL_DIRECTIONS := 16
const ROTATION_STEP := 22.5 # degrees
#var directions = ["southwest", "west", "northwest", "north", "northeast", "east", "southeast", "south"]
var directions = [
	"southwest",
	"south-southwest",
	"south",
	"south-southeast",
	"southeast",
	"east-southeast",
	"east",
	"east-northeast",
	"northeast",
	"north-northeast",
	"north",
	"north-northwest",
	"northwest",
	"west-northwest",
	"west",
	"west-southwest"
]
var turret = 0
var current_index := 0

# Called when the node enters the scene tree for the first time.
func _ready():
	await get_tree().process_frame # Let the scene render
	_capture_next()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _capture_next():
	get_node("Node3D/Sketchfab_Scene/Sketchfab_model/vehicle-ifv-dmm08_fbx/Object_2/RootNode/BODY_body/Turret").rotation_degrees.y = current_index * ROTATION_STEP
	if current_index >= TOTAL_DIRECTIONS:
		print("Done capturing all directions.")
		return
	
	# Wait one frame before capturing
	await get_tree().process_frame

	for turret_direction in directions:	
		var tur_key = directions.find(turret_direction)
		# Capture screenshot
		var img := get_viewport().get_texture().get_image()
		#var filename := "res://models/caps/model_%s_%s.png" % [directions[current_index], turret_direction]
		var filename := "res://models/caps/model_%s_%s.png" % [current_index, tur_key]
		img.save_png(filename)
		print("Saved: ", filename)
		turret += 1
		get_node("Node3D/Sketchfab_Scene/Sketchfab_model/vehicle-ifv-dmm08_fbx/Object_2/RootNode/BODY_body/Turret").rotation_degrees.y -= ROTATION_STEP
		
		await get_tree().process_frame

	# Rotate the model (this node)
	$Node3D/Sketchfab_Scene.rotation_degrees.y -= ROTATION_STEP
	current_index += 1
	
	# Call this again after a frame to capture the next rotation
	await get_tree().process_frame
	_capture_next()
