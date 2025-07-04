extends TileMapLayer
var _engine


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_engine = get_tree().get_nodes_in_group("nodes_engine")[0]
	_engine.transactions.push_back({"player": _engine.PLAYER, "type": "deposit", "value": 5000})

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
