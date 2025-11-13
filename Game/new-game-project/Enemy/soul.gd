extends CharacterBody2D

@export var move_speed = 75
@export var health = 2
@export var damage = 1

@onready var animation_tree = $AnimationTree
@onready var state_machine = animation_tree.get("parameters/playback")
@onready var hurtbox = $Hurtbox  # Area2D to detect player's attack

var player = null
var chasing = false
var alive = true

func _physics_process(_delta):
	if not alive:
		return
	
	if chasing and player:
		var direction = (player.position - position).normalized()
		velocity = direction * move_speed
		animation_tree.set("parameters/Walk/blend_position", direction)
		state_machine.travel("Walk")
		move_and_slide()
	else:
		state_machine.travel("Idle")

func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player = body
		chasing = true

func _on_area_2d_body_exited(body: Node2D) -> void:
	if body == player:
		player = null
		chasing = false

# Called when player hits this enemy
func _on_hurtbox_area_entered(area: Area2D):
	if area.name == "Hitbox" and alive:
		take_damage(1)

# Called by player’s hitbox
func take_damage(amount: int):
	health -= amount
	print("Enemy took damage, health:", health)
	if health <= 0:
		die()

# Optional method: used by player.hurtbox to detect this enemy
func deals_damage():
	return damage

func die():
	alive = false
	print("Enemy died!")
	state_machine.travel("Death")  # if you have a death animation
	await get_tree().create_timer(0.3).timeout
	queue_free()
