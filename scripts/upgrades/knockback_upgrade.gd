extends Upgrade
#Dash hits already push enemies away, every level adds more push


@export var strength : float = 300 #Knockback added per level (pixels/s)


func apply(player: CharacterBody2D) -> void:
	player.knockback += strength


func get_card_text(player: CharacterBody2D) -> String:
	return "%s\nKnockback: %s -> %s" % [description, format_stat(player.knockback), format_stat(player.knockback + strength)]
