extends CanvasLayer


@export var player : CharacterBody2D
@export var hint_time : float = 8 #Seconds the controls hint stays before fading


func _ready() -> void:
	Audio.play_music(Audio.MUSIC_GAME) #The HUD is only in the game scene, so the game music starts here
	player.health_changed.connect(_on_player_health_changed)
	player.xp_changed.connect(_on_player_xp_changed)
	_on_player_health_changed(player.health, player.max_health)
	_on_player_xp_changed(player.xp, player.xp_to_level, player.level)
	#Controls hint at the start of every run, then it fades out
	var fade = create_tween()
	fade.tween_interval(hint_time)
	fade.tween_property(%ControlsHint, "modulate:a", 0.0, 1.0)
	fade.tween_callback(%ControlsHint.hide)


func _on_player_health_changed(health: float, max_health: float) -> void:
	%HealthBar.max_value = max_health
	%HealthBar.value = health


func _on_player_xp_changed(xp: float, xp_to_level: float, _level: int) -> void:
	%XPBar.max_value = xp_to_level
	%XPBar.value = xp
