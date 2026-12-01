extends Node2D

@export var player : CharacterBody2D
@export var enemy : PackedScene
@export var enemy_types : Array[Enemy] = [] #Each spawned enemy picks one, weighted by spawn_weight

@export var distance : float = 700 #Just outside the screen, now that the camera follows the player
@export var spawn_interval : int = 1

@export var wave_interval : int = 2 #Minutes between waves
@export var wave_size : int = 30 #Enemies in the first wave
@export var wave_growth : int = 10 #Extra enemies added to each next wave
@export var wave_duration : float = 15 #Seconds it takes to spawn the whole wave

var minute : int:
	set(value):
		minute= value
		%Minute.text= str(value)

var second : int:
	set(value):
		second = value
		if second >= 60:
			second -= 60
			minute += 1
		%Second.text = str(second).lpad(2, '0')

func spawn(pos: Vector2):
	var enemy_instance = enemy.instantiate()

	enemy_instance.position = pos
	enemy_instance.player_reference = player
	enemy_instance.type = pick_enemy_type()

	get_tree().current_scene.add_child(enemy_instance)

func pick_enemy_type() -> Enemy:
	var available = enemy_types.filter(func(t): return minute >= t.min_minute)
	if available.is_empty():
		return null
	var total = 0.0
	for enemy_type in available:
		total += enemy_type.spawn_weight
	var roll = randf() * total
	for enemy_type in available:
		roll -= enemy_type.spawn_weight
		if roll <= 0:
			return enemy_type
	return available.back()


func get_random_position() -> Vector2:
	return player.position + distance * Vector2.RIGHT.rotated(randf_range(0, 2 * PI ))


func amount(number : int = 1):
	for i in range(number):
		spawn(get_random_position())


func _on_timer_timeout() -> void:
	second += 1
	#Every spawn_interval seconds spawn 1 enemy, plus 1 extra per minute played
	if second % spawn_interval == 0:
		amount(1 + minute)
	#Wave every wave_interval minutes, right when the minute changes
	if second == 0 and minute % wave_interval == 0:
		@warning_ignore("integer_division")
		var wave_number = minute / wave_interval
		spawn_wave(wave_size + wave_growth * (wave_number - 1))


func spawn_wave(number : int) -> void:
	#Spread the wave over wave_duration seconds instead of spawning it all at once
	var delay = wave_duration / number
	for i in range(number):
		spawn(get_random_position())
		await get_tree().create_timer(delay, false).timeout
