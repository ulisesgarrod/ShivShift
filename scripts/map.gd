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

var generated_chunks : Dictionary = {} #Chunks already filled (Vector2i -> true)
var last_chunk : Vector2i = Vector2i(999999, 999999)
var decor_total_weight : float = 0


func _ready() -> void:
	for weight in decor_tiles.values():
		decor_total_weight += weight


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


func pick_decor(rng: RandomNumberGenerator) -> Vector2i:
	var roll = rng.randf() * decor_total_weight
	for tile in decor_tiles:
		roll -= decor_tiles[tile]
		if roll <= 0:
			return tile
	return decor_tiles.keys().back()
