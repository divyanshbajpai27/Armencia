extends CharacterBody2D

@export var move_speed : float  = 100
@export var starting_direction : Vector2 = Vector2(0,1)
@export var inventory_limit = 10
@export var health := 3

@onready var animation_tree = $AnimationTree
@onready var attack_overlay = $AttackOverlay
@onready var coords_label = $"../CanvasLayer/PositionLabel"
@onready var trees_tilemap = $"../TileMap/Trees"
@onready var chopped_tree = $"../TileMap/Ground Elements"
@onready var world = $".."
@onready var state_machine = animation_tree.get("parameters/playback")
@onready var hitbox = $Hitbox
@onready var hurtbox = $Hurtbox

enum PlayerState { IDLE, WALK, AXE }
var current_state = PlayerState.IDLE

var inventory = {"wood": 0, "stone": 0}
var inventory_size = 0
var collect = true

var prev_location = "X: " + str(floor(position.x / 16)) + " Y: " + str(floor(position.y / 16))
var last_direction = Vector2.DOWN

signal damaged()
signal died()

func _ready():
	update_animation_parameters(starting_direction)
	change_state(PlayerState.IDLE)
	#hitbox.connect("area_entered", Callable(self, "_on_hitbox_area_entered"))
	#hurtbox.connect("area_entered", Callable(self, "_on_hurtbox_area_entered"))

func _physics_process(_delta):
	var input_direction = Vector2(
		Input.get_action_strength("right") - Input.get_action_strength("left"),
		Input.get_action_strength("down") - Input.get_action_strength("up")
	).normalized()
	
	velocity = input_direction * move_speed
	move_and_slide()
	
	if input_direction != Vector2.ZERO:
		last_direction = input_direction
		update_animation_parameters(input_direction)
		change_state(PlayerState.WALK)
	elif Input.get_action_strength("axe"):
		change_state(PlayerState.AXE)
		attack_tree(last_direction)
	else:
		change_state(PlayerState.IDLE)

	if velocity != Vector2.ZERO:
		var location = "X: " + str(floor(position.x / 16)) + ", Y: " + str(floor(position.y / 16))
		if prev_location != location:
			coords_label.text = location
			prev_location = location

func update_animation_parameters(move_input: Vector2):
	if move_input != Vector2.ZERO:
		animation_tree.set("parameters/Idle/blend_position", move_input)
		animation_tree.set("parameters/Walk/blend_position", move_input)
		animation_tree.set("parameters/Axe/blend_position", move_input)

func change_state(new_state):
	if current_state == new_state:
		return
	current_state = new_state
	match current_state:
		PlayerState.WALK:
			state_machine.travel("Walk")
		PlayerState.IDLE:
			state_machine.travel("Idle")
		PlayerState.AXE:
			state_machine.travel("Axe")

func attack_tree(input_direction):
	var attack_position = position + (input_direction * 16)
	var tile_pos = trees_tilemap.local_to_map(attack_position)
	
	hitbox.position = input_direction * 12
	hitbox.rotation = input_direction.angle()
	hitbox.monitoring = true

	attack_overlay.position = input_direction * 16
	attack_overlay.visible = true

	if trees_tilemap.get_cell_source_id(tile_pos) != -1:
		chopped_tree.set_cell(tile_pos, 1, Vector2i(3,2))
		trees_tilemap.erase_cell(tile_pos)
		print("Tree chopped at: ", tile_pos)
		var n_drops = randi_range(1,2)
		for i in n_drops:
			drop_wood(tile_pos)

	await get_tree().create_timer(0.3).timeout
	hitbox.monitoring = false
	attack_overlay.visible = false

func _on_hitbox_area_entered(area):
	if area.has_method("take_damage"):
		area.take_damage(1)

func _on_hurtbox_area_entered(area: Area2D):
	print("Player hurtbox triggered by:", area.name)
	if area.is_in_group("enemy_attack"):
		print("It’s a real enemy attack!")
		take_damage(1)




func take_damage(amount: int):
	health -= amount
	emit_signal("damaged")
	print("Player damaged! Health: ", health)
	if health <= 0:
		die()

func die():
	print("Player died.")
	emit_signal("died")
	queue_free()

func drop_wood(tile_pos):
	var wood_scene = preload("res://Object/collectible.tscn").instantiate()
	wood_scene.position = tile_pos * 16
	wood_scene.collectible_type = "wood"
	wood_scene.value = 1

	var sprite = Sprite2D.new()
	sprite.texture = preload("res://Object/Basic_tools_and_meterials.png")
	wood_scene.add_child(sprite)

	world.add_child(wood_scene)

func collect_item(item_type: String, amount: int):
	if inventory_size + amount > inventory_limit:
		amount = inventory_limit - inventory_size
	inventory[item_type] += amount
	inventory_size += amount
	if inventory_size >= inventory_limit:
		collect = false
	print("Collected:", item_type, "Total:", inventory[item_type])
