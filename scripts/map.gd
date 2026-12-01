extends Node2D
#Endless map: fills grass and random decor in chunks around the target as it moves.
#Tiles painted by hand in the editor are kept, only empty cells get filled.


@export var target : Node2D #Usually the player
@export var chunk_size : int = 16 #Chunk width/height in tiles
@export var ground_tile : Vector2i = Vector2i(3, 3) #Plain grass in the atlas
@export var decor_chance : float = 0.06 #Chance of a decor tile on each grass cell
@export var decor_tiles : Dictionary = { #Atlas coords -> weight
	Vector2i(6, 3): 8, Vector2i(6, 4): 7, Vector2i(5, 5): 4, Vector2i(6, 5): 3,
	Vector2i(14, 2): 1, Vector2i(15, 2): 2, Vector2i(16, 2): 2,
	Vector2i(14, 3): 2, Vector2i(15, 3): 2, Vector2i(16, 3): 3,
	Vector2i(14, 4): 1, Vector2i(15, 4): 1,
}
@export var map_seed : int = 7

@export_group("Props")
@export var props_parent : Node2D #Y-sorted node where trees go, so characters can walk behind them
@export var safe_radius : float = 220 #No lakes or trees this close to where the player starts
@export var lake_chance : float = 0.22 #Chance of a lake in each chunk
@export var max_trees_per_chunk : int = 3
@export var lake_textures : Array[Texture2D] = [
	preload("res://assets/tiles/lake_1.png"),
	preload("res://assets/tiles/lake_2.png"),
	preload("res://assets/tiles/lake_3.png"),
]
const OBSTACLE_LAYER = 4 #Physics layer 3, player and enemies collide with it
const TILES = preload("res://assets/tiles/pixel_woods.png")
#Trees cut from the tileset: atlas rect in pixels, where its feet are inside that rect, trunk radius, weight
const TREES = [
	{"region": Rect2(272, 0, 64, 96), "feet": Vector2(32, 76), "radius": 9.0, "weight": 1.0},
	{"region": Rect2(272, 96, 32, 32), "feet": Vector2(16, 29), "radius": 4.0, "weight": 3.0},
	{"region": Rect2(304, 96, 32, 32), "feet": Vector2(16, 29), "radius": 4.0, "weight": 3.0},
	{"region": Rect2(224, 80, 32, 16), "feet": Vector2(16, 13), "radius": 5.0, "weight": 1.0},
]
#Small things that float in lakes (atlas rects in pixels)
const LAKE_DECOR = [Rect2(224, 128, 16, 16), Rect2(240, 128, 16, 16), Rect2(256, 128, 16, 16), Rect2(224, 112, 16, 16), Rect2(240, 112, 16, 16), Rect2(256, 112, 16, 16)]

var generated_chunks : Dictionary = {} #Chunks already filled (Vector2i -> true)
var last_chunk : Vector2i = Vector2i(999999, 999999)
var decor_total_weight : float = 0
var safe_center : Vector2
var lake_shapes : Dictionary = {} #Lake texture -> collision polygons
var lake_masks : Dictionary = {} #Lake texture -> BitMap of its water
var lakes_node : Node2D


func _ready() -> void:
	for weight in decor_tiles.values():
		decor_total_weight += weight
	#Lakes lie flat on the ground, so they live in the map under every character
	lakes_node = Node2D.new()
	lakes_node.name = "Lakes"
	lakes_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(lakes_node)
	for texture in lake_textures:
		var mask = BitMap.new()
		mask.create_from_image_alpha(texture.get_image())
		lake_masks[texture] = mask
		lake_shapes[texture] = mask.opaque_to_polygons(Rect2i(Vector2i.ZERO, mask.get_size()), 2.0)
	if target:
		safe_center = target.global_position


func _process(_delta: float) -> void:
	if target == null:
		return
	var chunk = get_chunk(target.global_position)
	if chunk == last_chunk:
		return
	last_chunk = chunk
	#Enough chunks to cover the whole visible screen plus one extra ring
	var chunk_pixels = Vector2($Ground.tile_set.tile_size * chunk_size)
	var view_size = get_viewport().get_visible_rect().size
	var radius = Vector2i(ceili(view_size.x / 2 / chunk_pixels.x) + 1, ceili(view_size.y / 2 / chunk_pixels.y) + 1)
	for x in range(chunk.x - radius.x, chunk.x + radius.x + 1):
		for y in range(chunk.y - radius.y, chunk.y + radius.y + 1):
			generate_chunk(Vector2i(x, y))


func get_chunk(world_position: Vector2) -> Vector2i:
	var cell = $Ground.local_to_map($Ground.to_local(world_position))
	return Vector2i(floori(float(cell.x) / chunk_size), floori(float(cell.y) / chunk_size))


func generate_chunk(chunk: Vector2i) -> void:
	if generated_chunks.has(chunk):
		return
	generated_chunks[chunk] = true
	#Same chunk always looks the same thanks to the seed
	var rng = RandomNumberGenerator.new()
	rng.seed = hash([map_seed, chunk])
	for x in range(chunk_size):
		for y in range(chunk_size):
			var cell = chunk * chunk_size + Vector2i(x, y)
			if $Ground.get_cell_source_id(cell) != -1:
				continue #Already painted, leave it as it is
			$Ground.set_cell(cell, 0, ground_tile)
			if rng.randf() < decor_chance and $Decor.get_cell_source_id(cell) == -1:
				$Decor.set_cell(cell, 0, pick_decor(rng))
	generate_props(chunk, rng)


#Places lakes and trees inside the chunk without overlapping each other or the start area
func generate_props(chunk: Vector2i, rng: RandomNumberGenerator) -> void:
	var tile_size = Vector2($Ground.tile_set.tile_size)
	var chunk_rect = Rect2($Ground.to_global(Vector2(chunk * chunk_size) * tile_size), tile_size * chunk_size)
	var taken : Array[Rect2] = []
	if rng.randf() < lake_chance:
		var texture : Texture2D = lake_textures[rng.randi() % lake_textures.size()]
		var rect = random_rect_in(chunk_rect, texture.get_size(), rng)
		if is_free(rect, taken):
			taken.append(rect.grow(12))
			add_lake(texture, rect.position, rng)
	var tree_total = 0.0
	for tree in TREES:
		tree_total += tree.weight
	for i in rng.randi_range(0, max_trees_per_chunk):
		var roll = rng.randf() * tree_total
		var tree = TREES.back()
		for option in TREES:
			roll -= option.weight
			if roll <= 0:
				tree = option
				break
		var rect = random_rect_in(chunk_rect, tree.region.size, rng)
		if is_free(rect, taken):
			taken.append(rect.grow(6))
			add_tree(tree, rect.position + tree.feet)


func random_rect_in(area: Rect2, size: Vector2, rng: RandomNumberGenerator) -> Rect2:
	var x = rng.randf_range(area.position.x, area.end.x - size.x)
	var y = rng.randf_range(area.position.y, area.end.y - size.y)
	return Rect2(Vector2(round(x), round(y)), size)


func is_free(rect: Rect2, taken: Array[Rect2]) -> bool:
	var closest = Vector2(clampf(safe_center.x, rect.position.x, rect.end.x), clampf(safe_center.y, rect.position.y, rect.end.y))
	if closest.distance_to(safe_center) < safe_radius:
		return false
	for other in taken:
		if rect.intersects(other):
			return false
	return true


func add_lake(texture: Texture2D, top_left: Vector2, rng: RandomNumberGenerator) -> void:
	var lake = StaticBody2D.new()
	lake.collision_layer = OBSTACLE_LAYER
	lake.collision_mask = 0
	lake.global_position = top_left
	lakes_node.add_child(lake)
	#Clear grass decor around the lake so nothing sits on the shore line
	var from = $Decor.local_to_map($Decor.to_local(top_left)) - Vector2i.ONE
	var to = $Decor.local_to_map($Decor.to_local(top_left + texture.get_size())) + Vector2i.ONE
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			$Decor.erase_cell(Vector2i(x, y))
	var sprite = Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	lake.add_child(sprite)
	for polygon in lake_shapes[texture]:
		var shape = CollisionPolygon2D.new()
		shape.polygon = polygon
		lake.add_child(shape)
	#A few lily pads, reeds and ripples, only where there is open water under the whole piece
	var mask : BitMap = lake_masks[texture]
	for i in rng.randi_range(1, 4):
		var spot = Vector2i(rng.randi_range(0, mask.get_size().x - 16), rng.randi_range(10, mask.get_size().y - 16))
		var fits = true
		for corner in [Vector2i(0, -6), Vector2i(15, -6), Vector2i(0, 15), Vector2i(15, 15)]:
			var p = spot + corner
			if p.y < 0 or p.y >= mask.get_size().y or not mask.get_bitv(p):
				fits = false
		if fits:
			var decor = Sprite2D.new()
			decor.texture = atlas(LAKE_DECOR[rng.randi() % LAKE_DECOR.size()])
			decor.centered = false
			decor.position = Vector2(spot)
			lake.add_child(decor)


func add_tree(tree: Dictionary, feet: Vector2) -> void:
	var body = StaticBody2D.new()
	body.collision_layer = OBSTACLE_LAYER
	body.collision_mask = 0
	body.global_position = feet
	props_parent.add_child(body)
	var sprite = Sprite2D.new()
	sprite.texture = atlas(tree.region)
	sprite.centered = false
	sprite.offset = -tree.feet
	body.add_child(sprite)
	var shape = CollisionShape2D.new()
	shape.shape = CircleShape2D.new()
	shape.shape.radius = tree.radius
	body.add_child(shape)


func atlas(region: Rect2) -> AtlasTexture:
	var texture = AtlasTexture.new()
	texture.atlas = TILES
	texture.region = region
	return texture


func pick_decor(rng: RandomNumberGenerator) -> Vector2i:
	var roll = rng.randf() * decor_total_weight
	for tile in decor_tiles:
		roll -= decor_tiles[tile]
		if roll <= 0:
			return tile
	return decor_tiles.keys().back()
