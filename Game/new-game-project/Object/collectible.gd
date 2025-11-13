extends Area2D

@export var collectible_type: String = "wood"  # Type of collectible
@export var value: int = 1  # Amount player gets
@onready var timer = $Timer
@onready var tween = create_tween()

var target = null  # Player reference
var collecting = false  # Prevent multiple triggers

func _ready():
	var start_pos = position - Vector2(0, 20)  # Spawn slightly above
	position = start_pos
	tween.tween_property(self, "position", position + Vector2(0, randi_range(5,25)), 0.8).set_trans(Tween.TRANS_BOUNCE)
	await tween.finished
	
	connect("body_entered", Callable(self, "_on_body_entered"))  
	timer.start(10)  # Auto-despawn after 10 seconds

	# Check if the player is already inside the area when the collectible spawns
	for body in get_overlapping_bodies():
		if body.name == "PlayerCat":
			_on_body_entered(body)

func _on_body_entered(body):
	if body.name == "PlayerCat" and not collecting:
		if body.inventory_size < body.inventory_limit:  # Check space before collecting
			target = body
			collecting = true
			animate_collection()
		else:
			print("Inventory full! Item stays.")

func animate_collection():
	if target.inventory_size >= target.inventory_limit:
		collecting = false
		return

	var tween2 = create_tween()
	tween2.tween_property(self, "position", target.position, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tween2.finished

	if target.inventory_size < target.inventory_limit:
		target.collect_item(collectible_type, value)
		queue_free()
	else:
		collecting = false


func _on_timer_timeout():
	queue_free()
