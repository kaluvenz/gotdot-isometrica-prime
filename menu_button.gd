extends TextureButton
var _engine
var _interface_game
var production_unit := PackedScene
var production_choice := ""
var production_cost_int = 0
var production_queue_amount = 0
var production_queue_last = 0
var progress = null

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	add_to_group("production_menu_buttons")
	_engine = get_tree().get_nodes_in_group("nodes_engine")[0]
	_interface_game = get_tree().get_nodes_in_group("nodes_interface_game")[0]

func init(unit, choice):
	production_choice = choice
	production_unit = unit
	$TextureRect.texture = _engine.unit_catelogue[choice].icon
	production_cost_int = _engine.unit_catelogue[choice].production_cost
	var production_cost = "$%.0f  " % production_cost_int
	$Label.text = production_cost
	$LabelQueue.text = "  %.0f   " % production_queue_amount

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if progress == null:
		$ProgressBar.hide()
	else:
		if progress >= 100:
			$ProgressBar.hide()
			progress = null
		else:
			$ProgressBar.show()
			$ProgressBar.value = progress
	
func queue_add(val):
	production_queue_amount += val
	$LabelQueue.text = "  %.0f   " % production_queue_amount
	
func queue_subtract(val):	
	production_queue_amount -= val
	$LabelQueue.text = "  %.0f   " % production_queue_amount
