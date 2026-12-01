extends Upgrade
#Every enemy killed heals the player


@export var heal_amount : float = 2 #Health per kill added on each pick


func apply(player: CharacterBody2D) -> void:
	player.heal_per_kill += heal_amount


func get_card_text(player: CharacterBody2D) -> String:
	return "%s\nHeal per kill: %s -> %s" % [description, format_stat(player.heal_per_kill), format_stat(player.heal_per_kill + heal_amount)]
