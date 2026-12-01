extends Upgrade
#Perfect dashes throw shivs at the closest enemies. Every next pick throws one more shiv that pierces one more enemy


const ShivThrower = preload("res://scripts/shiv_thrower.gd")

@export var damage_scale : float = 1 #Shiv damage = dash damage x this


func apply(player: CharacterBody2D) -> void:
	var thrower = player.get_node_or_null("ShivThrower")
	if thrower == null:
		thrower = ShivThrower.new()
		thrower.name = "ShivThrower"
		thrower.damage_scale = damage_scale
		player.add_child(thrower)
	else:
		thrower.count += 1
		thrower.pierce += 1


func get_card_text(player: CharacterBody2D) -> String:
	var thrower = player.get_node_or_null("ShivThrower")
	if thrower == null:
		return "%s\n\nShivs: 1\nDamage: %s" % [description, format_stat(player.base_dash_damage * damage_scale)]
	return "%s\nShivs: %s -> %s\nPierce: %s -> %s" % [description, thrower.count, thrower.count + 1, thrower.pierce, thrower.pierce + 1]
