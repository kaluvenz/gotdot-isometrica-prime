extends RichTextLabel
var types = {
	"primary": "Primary",
	"secondary": "Secondary",
}
var statuses = {
	"active": "Active",
	"completed": "Completed",
	"failed": "Failed"
}
var type
var status
var content
var prepend = "[font_size=12]"
var append = "[/font_size]"
var tick = "✓"
var cross = "╳"


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	update_status(status)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
	
func update_status(new_status):
	var icon = ""
	if new_status == "active":
		icon = ""
	elif new_status == "completed":
		icon = " " +tick
		prepend += "[s]"
		append = "[/s]" + append
	elif new_status == "failed":
		icon =  " " +cross
		prepend += "[s]"
		append = "[/s]" + append
		
	if type == "primary":
		prepend += "[color=forestgreen]"
		append = "[/color]" + append
	elif type == "secondary":		
		prepend += "[color=royalblue]"
		append = "[/color]" + append
		
	text = prepend + content + icon + append	
