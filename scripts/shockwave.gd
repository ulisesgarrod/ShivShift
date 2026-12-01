extends Node
#Added to the player by the Shockwave upgrade. When a perfect dash ends, hits and pushes every enemy around


const Ring = preload("res://scripts/shockwave_ring.gd")

var radius : float = 80
var damage_scale : float = 1 #Shockwave damage = dash damage x this
var push : float = 350 #Knockback in pixels/s

@onready var player : CharacterBody2D = get_parent()


func _ready() -> void:
	player.perfect_dash_finished.connect(_on_perfect_dash_finished)


func _on_perfect_dash_finished() -> void:
	var origin = player.global_position
	Audio.play("shockwave")
	player.shake_camera(8)
	var ring = Ring.new()
	ring.radius = radius
	ring.global_position = origin
	get_tree().current_scene.add_child(ring)
	var damage = player.base_dash_damage * damage_scale
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var offset = enemy.global_position - origin
		if offset.length() > radius:
			continue
		if enemy.has_method("apply_knockback"):
			enemy.apply_knockback(offset.normalized() * push)
		enemy.take_damage(damage) #Last, it may kill the enemy
