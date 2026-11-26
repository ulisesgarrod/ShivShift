extends Upgrade
#Unlocks the Fire Trail. Its stats are raised later by the Fire Trail boosts


const FireTrail = preload("res://scripts/fire_trail.gd")

@export var base_damage : float = 1 #Damage per burn
@export var base_lifetime : float = 2 #Seconds each fire patch lasts


func apply(player: CharacterBody2D) -> void:
	var trail = FireTrail.new()
	trail.name = "FireTrail"
	trail.base_damage = base_damage
	trail.base_lifetime = base_lifetime
	player.add_child(trail)


func get_card_text(_player: CharacterBody2D) -> String:
	return "%s\n\nBurn damage: %s\nDuration: %ss" % [description, format_stat(base_damage), format_stat(base_lifetime)]
