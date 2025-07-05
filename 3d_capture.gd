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
var turret_node = "Node3D/Sketchfab_Scene/Sketchfab_model/453324551d274e27952a34af01bf4fbf_fbx/RootNode/Turret"

# Called when the node enters the scene tree for the first time.
func _ready():
	await get_tree().process_frame # Let the scene render
	_capture_next()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _capture_next():
	#get_node(turret_node).rotation_degrees.y = current_index * ROTATION_STEP
	if current_index >= TOTAL_DIRECTIONS:
		print("Done capturing all directions.")
		return
	
	# Wait one frame before capturing
	await get_tree().process_frame
	
	#cap_basic()
	#cap_turreted()
	#cap_animated()
	var player = get_node("Node3D/Sketchfab_Scene/AnimationPlayer")
	player.play("work")
	player.pause()
	var shot_duration = player.current_animation_length / 16
	for index in range(directions.size()):
		player.seek(index * shot_duration, true)
		await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		var filename := "res://models/caps/model_%s_%s.png" % [directions[current_index], str(index).pad_zeros(3)]
		img.save_png(filename)
		print("Saved: ", filename)		
		await get_tree().process_frame

	# Rotate the model (this node)
	$Node3D.rotation_degrees.y += ROTATION_STEP
	current_index += 1
	
	# Call this again after a frame to capture the next rotation
	await get_tree().process_frame
	_capture_next()

func cap_basic():
	var filename := "res://models/caps/model_%s_%s.png" % [current_index, 0]	
	var img := get_viewport().get_texture().get_image()
	img.save_png(filename)
	print("Saved: ", filename)
	await get_tree().process_frame
	
func cap_turreted():	
	for turret_direction in directions:	
		var tur_key = directions.find(turret_direction)
		var img := get_viewport().get_texture().get_image()
		var filename := "res://models/caps/model_%s_%s.png" % [directions[current_index], turret_direction]
		img.save_png(filename)
		print("Saved: ", filename)
		turret += 1
		turret_node.rotation_degrees.y += ROTATION_STEP
		
		await get_tree().process_frame
		
func cap_animated():
	var player = get_node("Node3D/Sketchfab_Scene/AnimationPlayer")
	player.play("work")
	player.pause()
	var shot_duration = player.current_animation_length / 16
	print(shot_duration)
	for index in range(0, directions.size() - 1):	
		player.seek(index * shot_duration)
		var img := get_viewport().get_texture().get_image()
		var filename := "res://models/caps/model_%s_%s.png" % [directions[index], index]
		#img.save_png(filename)
		print("Saved: ", filename)		
		await get_tree().process_frame
	#player.play("work")
			
