extends CharacterBody2D


@export var player_reference : CharacterBody2D
@export var type : Enemy
@export var health : float = 1
@export var xp_orb : PackedScene = preload("res://scenes/xp_orb.tscn")
var direction : Vector2
var speed : float = 100


func _ready() -> void:
	#If an EnemyType is assigned, health comes from it
	if type:
		health = type.health


func _physics_process(_delta: float) -> void:
	velocity = (player_reference.global_position - global_position).normalized() * speed
	move_and_slide()


func take_damage(amount : float) -> void:
	health -= amount
	if health <= 0:
		die()
		return
	#White flash to show the hit
	$Sprite2D.modulate = Color(3, 3, 3)
	create_tween().tween_property($Sprite2D, "modulate", Color.WHITE, 0.15)


func die() -> void:
	#Drop an XP orb where the enemy died
	var orb = xp_orb.instantiate()
	orb.global_position = global_position
	get_tree().current_scene.add_child.call_deferred(orb)
	queue_free()
