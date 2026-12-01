extends Upgrade
#Lets the player walk while charging the dash. The first pick unlocks it, the next ones make it faster


@export var unlock_percent : float = 30 #Speed while charging on the first pick (30 = 30% of normal speed)
@export var percent_per_level : float = 15 #Extra speed on every next pick


func apply(player: CharacterBody2D) -> void:
	player.charge_move_factor = get_new_factor(player)


func get_new_factor(player: CharacterBody2D) -> float:
	if player.charge_move_factor <= 0:
		return unlock_percent / 100
	return player.charge_move_factor + percent_per_level / 100


func get_card_text(player: CharacterBody2D) -> String:
	var now = player.charge_move_factor * 100
	var next = get_new_factor(player) * 100
	if now <= 0:
		return "%s\n\nSpeed while charging: %s%%" % [description, format_stat(next)]
	return "%s\nSpeed while charging: %s%% -> %s%%" % [description, format_stat(now), format_stat(next)]
