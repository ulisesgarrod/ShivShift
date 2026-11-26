extends Upgrade
#Raises one of the player's stats by a percentage of its current value


@export var stat : String #Name of the variable in player.gd (e.g. "speed")
@export var stat_label : String #Name shown on the card (e.g. "Move speed")
@export var percent : float = 10 #10 = +10%


func apply(player: CharacterBody2D) -> void:
	player.set(stat, get_new_value(player))


func get_new_value(player: CharacterBody2D) -> float:
	return player.get(stat) * (1 + percent / 100)


func get_card_text(player: CharacterBody2D) -> String:
	return "%s\n%s: %s -> %s (+%s%%)" % [description, stat_label, format_stat(player.get(stat)), format_stat(get_new_value(player)), format_stat(percent)]
