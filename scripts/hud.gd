extends CanvasLayer


@export var player : CharacterBody2D


func _ready() -> void:
	player.xp_changed.connect(_on_player_xp_changed)
	_on_player_xp_changed(player.xp, player.xp_to_level, player.level)


func _on_player_xp_changed(xp: float, xp_to_level: float, _level: int) -> void:
	%XPBar.max_value = xp_to_level
	%XPBar.value = xp
