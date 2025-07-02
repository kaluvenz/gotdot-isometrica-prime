extends Node3D

@onready var camera = $Camera3D
@onready var main_light = $SunLight  # Or DirectionalLight3D
@onready var fill_light = $FillLight  # Or DirectionalLight3D
@onready var target = $Node3D

var current_angle = 0
var total_views = 16
var radius = 5.0
var height = 3.0
var shots_taken = 0

var directions = [
	"west",
	"west-southwest",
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
]

func _ready():
	take_next_shot()

func take_next_shot():
	if shots_taken >= total_views:
		print("Done.")
		return

	# Position the camera
	var angle_rad = deg_to_rad(current_angle)
	var cam_x = radius * cos(angle_rad)
	var cam_z = radius * sin(angle_rad)
	var cam_pos = Vector3(cam_x, height, cam_z)
	var target_pos = target.global_transform.origin

	camera.global_position = cam_pos
	camera.look_at(target_pos, Vector3.UP)

	# Main light behind target (as before)
	var offset = cam_pos - target_pos
	var light_pos = target_pos - Vector3(offset.x, 0, offset.z)
	light_pos.y = height + 2.0
	main_light.global_position = light_pos
	main_light.look_at(target_pos, Vector3.UP)

	# Fill light at camera position
	var fill_pos = Vector3(cam_pos.x, 0.1, cam_pos.z)
	fill_light.global_position = fill_pos
	fill_light.look_at(target_pos, Vector3.UP)

	# Optional: make sure fill light has lower intensity
	fill_light.light_energy = 0.3  # or any lower value

	await RenderingServer.frame_post_draw  # Ensure frame renders

	# Replace with your capture function:
	capture_view(shots_taken)

	current_angle += 360.0 / total_views
	shots_taken += 1

	# Delay or yield so we can take the next shot
	await get_tree().create_timer(0.1).timeout
	take_next_shot()
	
func capture_view(shots_taken):
	pass
	var img := get_viewport().get_texture().get_image()
	var filename := "res://models/caps/turret_%s.png" % [directions[shots_taken]]
	img.save_png(filename)
	print("Saved: ", filename)
	
