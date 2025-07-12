extends Node2D
var _root
var _engine
var playable_area
var map_name = "default"
var fog
var mask_image : Image
var mask_texture : ImageTexture
var fog_mask_image
var fog_brush_image
var drawn_a_fog = false
var mask_factor = 10
var fog_vision = 1280
var fog_update_timer := 0.0
var fog_update_interval := 0.033  # seconds
var shroud_layer
var _area_detector = null
var _area_detector_last_call = 0
var oil_tiles = null
var slab_atlas = 0
var slab_atlas_coords = Vector2(2,7)


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	add_to_group("nodes_map")
	_root = get_tree().get_nodes_in_group("nodes_root")[0]
	_engine = get_tree().get_nodes_in_group("nodes_engine")[0]
	
	var map_instance = load("res://maps/"+map_name+".tscn").instantiate()
	add_child(map_instance)
	
	shroud_layer = $Terrain.duplicate()
	shroud_layer.set_script(null)
	add_child(shroud_layer)
	shroud_layer.clear()
	shroud_layer.tile_set = preload("res://tiles/black.tres")
	shroud_layer.z_index = 100
	#shroud_layer.hide()

	for x in $Terrain.get_used_cells():
		shroud_layer.set_cell(x, 1, Vector2i(0,0))
	
	#var tile_size = $Terrain.tile_set.tile_size
	#var used_rect = $Terrain.get_used_rect()
	#playable_area = Vector2(used_rect.size.x * tile_size.x,  used_rect.size.y * tile_size.y)

	var tile_size = $Terrain.tile_set.tile_size
	var used_rect = $Terrain.get_used_rect()
	var top_left = $Terrain.map_to_local(used_rect.position)
	var bottom_right = $Terrain.map_to_local(used_rect.position + used_rect.size)
	playable_area = bottom_right - top_left

	var fog_texture = load("res://textures/black.png") as CompressedTexture2D
	var fog_scale = Vector2(playable_area.x / fog_texture.get_size().x, playable_area.y / fog_texture.get_size().y)
	$FogLayerSprite.position = Vector2(0, 0)
	#$FogLayerSprite.rotation_degrees = 45 
	$FogLayerSprite.texture = fog_texture
	$FogLayerSprite.scale = fog_scale
	create_fog_of_war_sprite()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	fog_update_timer += delta
	if fog_update_timer >= fog_update_interval:
		reveal_fog_of_war_sprite(_engine.PLAYER)
		for unit in _engine.units.filter(func (u): return u.player == _engine.PLAYER):
			hide_shroud_tiles(get_tiles_in_radius_scaled($Terrain.local_to_map(unit.global_position), 6))
		fog_update_timer = 0.0
		
	# Free up our area detector if it's not been used for a couple of seconds	
	if _area_detector != null and _area_detector_last_call < Time.get_ticks_msec() - 2000:
		_area_detector.queue_free()
		_area_detector = null
		
	if oil_tiles == null:
		populate_oil_tiles(get_node("Terrain"))		
	
func create_fog_of_war_sprite():
	fog_mask_image = Image.create(playable_area.x / mask_factor, playable_area.y / mask_factor, false, Image.FORMAT_RGBA8)
	fog_mask_image.fill(Color(0, 0, 0, 1))
	mask_texture = ImageTexture.create_from_image(fog_mask_image)

	fog_brush_image = preload("res://textures/vision_circle_large_clean.png").get_image()	
	fog_brush_image.resize(fog_vision / mask_factor, fog_vision / mask_factor / 2, Image.INTERPOLATE_NEAREST)
	
func reveal_fog_of_war_sprite(player):

	# Create our full black mask image
	
	fog_mask_image.fill(Color(0, 0, 0, 1))
	
	# Loop though all of our units and stamp a circle out based on their position
	for unit in get_tree().get_nodes_in_group("entities_unit"):
		if unit.player == player:
			var world_pos = unit.get_center_position(fog_vision / 2, fog_vision / 4)
			var fog_pos = ((playable_area / 2) + world_pos) / mask_factor
			fog_mask_image.blit_rect_mask(fog_brush_image, fog_brush_image, Rect2i(Vector2i.ZERO, fog_brush_image.get_size()), fog_pos.floor())
			
	# Pass this mask image to the shader
	mask_texture = ImageTexture.create_from_image(fog_mask_image)
	mask_texture.update(fog_mask_image)
	var shader_material = $FogLayerSprite.material as ShaderMaterial
	shader_material["shader_parameter/mask_texture"] = mask_texture	
	
func populate_oil_tiles(tilemap_layer: TileMapLayer) -> void:	
	oil_tiles = []
	for cell in tilemap_layer.get_used_cells():
		if tilemap_layer.get_cell_tile_data(cell) != null and tilemap_layer.get_cell_tile_data(cell).get_custom_data("resource_type") == "oil":
			print("Oil Tile :", Vector2i(cell))
			oil_tiles.push_front({
				"cell": Vector2i(cell),
				"amount": tilemap_layer.get_cell_tile_data(cell).get_custom_data("resource_amount")
			})		
	
func get_tiles_in_radius_scaled(center: Vector2i, radius: int) -> Array:
	radius *= 2
	var tiles := []
	var x_scale = 2  # or experiment to find a good scale

	for dx in range(-radius, radius + 1):
		for dy in range(-radius, radius + 1):
			var scaled_offset = Vector2(dx * x_scale, dy)
			if scaled_offset.length() <= radius:
				tiles.append(center + Vector2i(dx, dy))
	return tiles
	
func tile_get_cell_from_global(possy):
	var tile_map = $Terrain
	var cell_coords: Vector2i = tile_map.local_to_map(possy)
	return cell_coords	
	
func hide_shroud_tiles(tiles):
	for tile in tiles:
		shroud_layer.set_cell(tile)
		if is_instance_valid(_engine.get_node("MapSubViewport/Minimap/TerrainShroud")):
			_engine.get_node("MapSubViewport/Minimap/TerrainShroud").set_cell(tile)
			
func tile_get_origin_coords(possy):
	var tile_map = get_node("Terrain")	
	var cell_coords: Vector2i = tile_map.local_to_map(possy)
	var snapped_pos: Vector2 = tile_map.map_to_local(cell_coords) - (Vector2(tile_map.tile_set.tile_size) / 2)
	snapped_pos += Vector2(0,16)
	return snapped_pos
	
func tile_get_global(possy):
	var tile_map = get_node("Terrain")
	return tile_map.to_global(possy)
	
func make_area_detector(center: Vector2, size: Vector2):
	_area_detector_last_call = Time.get_ticks_msec()
	if _area_detector == null:		
		_area_detector = Area2D.new()
		var shape = CollisionShape2D.new()
		shape.name = "NodesWithinShape"
		var rect_shape = RectangleShape2D.new()
		rect_shape.extents = size / 2.0
		shape.shape = rect_shape
		_area_detector.add_child(shape)
		_area_detector.global_position = center
		_area_detector.collision_layer = 1
		_area_detector.collision_mask = 1  # Set this to match the units you want to detect
		_area_detector.monitoring = true
		_area_detector.monitorable = false
		add_child(_area_detector)
	else:
		_area_detector.get_node("NodesWithinShape").shape.extents = size / 2.0
		_area_detector.global_position = center	
	
func get_nodes_within(center: Vector2, size: Vector2):
	make_area_detector(center, size)
		
	var overlaps = _area_detector.get_overlapping_areas()	
	var bodies = []
	for overlap in overlaps:
		if overlap.name == "BodyCollision" and overlap.get_parent().is_in_group("entities_unit"):
			bodies.push_back(overlap.get_parent())
	return bodies	
	
func get_tiles_adjacent(center: Vector2):
	var tilemap = $Terrain
	var tile = tilemap.local_to_map(center)
	var tiles = []	
	tiles.push_back(tile)
	for neighbour in range(0, 15):
		var t = tilemap.get_neighbor_cell(tile, neighbour)
		tiles.push_back(t)
	
	return tiles
