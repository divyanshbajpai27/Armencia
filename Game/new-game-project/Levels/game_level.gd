extends Node2D

@onready var Ground = $TileMap/Ground
@onready var Elements = $"TileMap/Ground Elements"
@onready var Trees = $TileMap/Trees
@onready var player = $PlayerCat

var chunk_size = 16
var generated_chunks = {}
var active_ghosts = {}  # Stores ghosts per chunk

const GHOST_SCENE = preload("res://Enemy/Soul.tscn")  # Load ghost scene

func _process(_delta):
	generate_chunk_near_player()
	despawn_far_chunks()

func generate_chunk_near_player():
	var player_chunk = get_chunk_coords(player.position)
	
	for x in range(-1, 2):
		for y in range(-1, 2):
			var chunk_coords = player_chunk + Vector2(x, y)
			if not generated_chunks.has(chunk_coords):
				generate_chunk(chunk_coords)
	
func get_chunk_coords(pposition: Vector2) -> Vector2:
	return Vector2(floor(pposition.x / (chunk_size * 16)), floor(pposition.y / (chunk_size * 16)))
	
func generate_chunk(chunk_coords: Vector2):
	var start_x = chunk_coords.x * chunk_size
	var start_y = chunk_coords.y * chunk_size
	
	var map_seed = hash(chunk_coords)
	seed(map_seed)
	
	generated_chunks[chunk_coords] = true
	
	for x in range(chunk_size):
		for y in range(chunk_size):
			var tile_pos = Vector2i(int(start_x + x), int(start_y + y))
			Ground.set_cell(tile_pos, 0, Vector2i(1,1))
			
			var Collidable_objects = [Vector2i(8,1), Vector2i(7,1), Vector2i(6,1), Vector2i(5,1), Vector2i(8,0), Vector2i(7,0), Vector2i(6,0), Vector2i(5,0), Vector2i(5,2), Vector2i(4,2), Vector2i(3,2)].pick_random()
			var Grass_patches = [Vector2i(0,5), Vector2i(1,5), Vector2i(2,5), Vector2i(3,5), Vector2i(4,5), Vector2i(5,5), Vector2i(0,6), Vector2i(1,6), Vector2i(2,6), Vector2i(3,6), Vector2i(4,6), Vector2i(5,6)].pick_random()
			
			if randf() < 0.01:
				Trees.set_cell(tile_pos, 1, Vector2i(0,0))
			if randf() < 0.02:
				Elements.set_cell(tile_pos, 1, Collidable_objects)
			if randf() < 0.03:
				Ground.set_cell(tile_pos, 0, Grass_patches)
	
	# Spawn ghosts randomly in the chunk
	spawn_ghosts(chunk_coords)

func spawn_ghosts(chunk_coords: Vector2):
	if randf() < 0.5:
		var ghost = GHOST_SCENE.instantiate()
		
		var chunk_world_pos = chunk_coords * chunk_size * 16
		
		var ghost_offset = Vector2(randf_range(0, chunk_size * 16), randf_range(0, chunk_size * 16))
		
		ghost.position = chunk_world_pos + ghost_offset
		
		add_child(ghost)
		
		if not active_ghosts.has(chunk_coords):
			active_ghosts[chunk_coords] = []
		active_ghosts[chunk_coords].append(ghost)

func despawn_far_chunks():
	var player_chunk = get_chunk_coords(player.position)
	var chunks_to_keep = []

	for x in range(-1, 2):
		for y in range(-1, 2):
			chunks_to_keep.append(player_chunk + Vector2(x, y))

	var chunks_to_remove = []
	for chunk in active_ghosts.keys():
		if chunk not in chunks_to_keep:
			chunks_to_remove.append(chunk)

	for chunk_coords in chunks_to_remove:
		for ghost in active_ghosts[chunk_coords]:
			if is_instance_valid(ghost):
				ghost.queue_free()
		active_ghosts.erase(chunk_coords)

		generated_chunks.erase(chunk_coords)
