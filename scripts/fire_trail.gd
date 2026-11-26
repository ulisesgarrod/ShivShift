extends Node
#Added to the player by the Fire Trail upgrade. Drops fire patches while dashing


@export var fire_patch : PackedScene = preload("res://scenes/fire_patch.tscn")
@export var patch_spacing : float = 16 #Pixels between patches

#Base stats, set by the Fire Trail upgrade
var base_damage : float = 1
var base_lifetime : float = 2
#Percentage bonuses from the Fire Trail boosts (0.25 = +25%)
var damage_bonus : float = 0
var lifetime_bonus : float = 0

var last_patch_position : Vector2

@onready var player : CharacterBody2D = get_parent()


func get_damage(extra_bonus: float = 0) -> float:
	return base_damage * (1 + damage_bonus + extra_bonus)


func get_lifetime(extra_bonus: float = 0) -> float:
	return base_lifetime * (1 + lifetime_bonus + extra_bonus)


func _physics_process(_delta: float) -> void:
	if not player.is_dashing:
		last_patch_position = player.global_position
		return
	if player.global_position.distance_to(last_patch_position) >= patch_spacing:
		drop_patch()


func drop_patch() -> void:
	var patch = fire_patch.instantiate()
	patch.global_position = player.global_position
	patch.damage = get_damage()
	patch.lifetime = get_lifetime()
	get_tree().current_scene.add_child(patch)
	last_patch_position = player.global_position
