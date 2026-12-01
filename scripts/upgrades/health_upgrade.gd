extends Upgrade
#Raises max health (and heals that same amount) and/or health regeneration


@export var max_health_bonus : float = 0 #Extra max health
@export var regeneration_bonus : float = 0 #Extra health recovered per second


func apply(player: CharacterBody2D) -> void:
	player.max_health += max_health_bonus
	player.regeneration += regeneration_bonus
	player.heal(max_health_bonus) #Also refreshes the health bar


func get_card_text(player: CharacterBody2D) -> String:
	var lines : Array[String] = [description]
	if max_health_bonus != 0:
		lines.append("Max health: %s -> %s" % [format_stat(player.max_health), format_stat(player.max_health + max_health_bonus)])
	if regeneration_bonus != 0:
		lines.append("Regeneration: %s/s -> %s/s" % [format_stat(player.regeneration), format_stat(player.regeneration + regeneration_bonus)])
	return "\n".join(lines)
