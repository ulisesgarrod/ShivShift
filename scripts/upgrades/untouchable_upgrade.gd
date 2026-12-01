extends Upgrade
#While dashing the player can't be hurt


func apply(player: CharacterBody2D) -> void:
	player.dash_invulnerable = true
