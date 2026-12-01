extends Node
#Added to the player by the Shiv Throw upgrade. Every perfect dash throws shivs at the closest enemies


@export var shiv_scene : PackedScene = preload("res://scenes/shiv.tscn")
@export var spread_degrees : float = 12 #Angle between shivs when there is no other enemy to aim at

var count : int = 1 #Shivs per perfect dash
var damage_scale : float = 1 #Shiv damage = dash damage x this
var pierce : int = 1

@onready var player : CharacterBody2D = get_parent()


func _ready() -> void:
	player.perfect_dash_started.connect(_on_perfect_dash_started)


func _on_perfect_dash_started(dash_direction: Vector2) -> void:
	Audio.play("shiv")
	var targets = closest_enemies(count)
	for i in count:
		var aim : Vector2
		if i < targets.size():
			aim = player.global_position.direction_to(targets[i].global_position)
		else:
			#Not enough enemies around: fan out along the dash direction
			var base = dash_direction if dash_direction != Vector2.ZERO else Vector2.RIGHT
			aim = base.rotated(deg_to_rad(spread_degrees * (i - (count - 1) / 2.0)))
		throw(aim)


func throw(aim: Vector2) -> void:
	var shiv = shiv_scene.instantiate()
	shiv.global_position = player.global_position
	shiv.direction = aim
	shiv.damage = player.base_dash_damage * damage_scale
	shiv.pierce = pierce
	get_tree().current_scene.add_child(shiv)


func closest_enemies(amount: int) -> Array:
	var enemies = get_tree().get_nodes_in_group("enemies")
	var origin = player.global_position
	enemies.sort_custom(func(a, b): return origin.distance_squared_to(a.global_position) < origin.distance_squared_to(b.global_position))
	return enemies.slice(0, amount)
