extends Upgrade
#Raises the Fire Trail stats by a percentage. Needs Fire Trail (set it in `requires`)


@export var damage_percent : float = 0 #25 = +25% damage
@export var lifetime_percent : float = 0 #25 = +25% duration


func apply(player: CharacterBody2D) -> void:
	var trail = player.get_node("FireTrail")
	trail.damage_bonus += damage_percent / 100
	trail.lifetime_bonus += lifetime_percent / 100


func get_card_text(player: CharacterBody2D) -> String:
	var trail = player.get_node_or_null("FireTrail")
	if trail == null:
		return description
	var lines : Array[String] = []
	if damage_percent != 0:
		lines.append("Burn damage: %s -> %s (+%s%%)" % [format_stat(trail.get_damage()), format_stat(trail.get_damage(damage_percent / 100)), format_stat(damage_percent)])
	if lifetime_percent != 0:
		lines.append("Duration: %ss -> %ss (+%s%%)" % [format_stat(trail.get_lifetime()), format_stat(trail.get_lifetime(lifetime_percent / 100)), format_stat(lifetime_percent)])
	return "\n".join(lines)
