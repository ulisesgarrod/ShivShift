extends CanvasLayer
#Run summary shown when the player dies. Stats appear one by one and count up, then the buttons show up


@export var player : CharacterBody2D
@export_file("*.tscn") var menu_scene : String = "res://scenes/main_menu.tscn"
@export var death_delay : float = 1.5 #Seconds to watch the death animation before the summary
@export var count_duration : float = 0.8 #Seconds each number takes to count up
@export var row_gap : float = 0.25 #Pause between one stat and the next

var skipped : bool = false
var count_tween : Tween #Number currently counting up
var buttons_shown : bool = false


func _ready() -> void:
	visible = false
	#Buttons take their space from the start (so the panel doesn't jump) but stay hidden and off
	%Buttons.modulate.a = 0
	for button in %Buttons.get_children():
		button.disabled = true
		button.focus_mode = Control.FOCUS_NONE
	player.died.connect(_on_player_died)


func _on_player_died() -> void:
	Engine.time_scale = 1.0 #In case the player died during a hit stop
	Audio.stop_music(death_delay)
	await get_tree().create_timer(death_delay).timeout
	Audio.play("game_over", 0)
	get_tree().paused = true
	var stats = [
		["Time survived", player.time_alive, format_time],
		["Level reached", player.level, format_int],
		["XP collected", player.total_xp, format_int],
		["Enemies killed", player.enemies_killed, format_int],
		["Perfect dashes", 100.0 * player.perfect_dashes / maxi(player.total_dashes, 1), format_percent],
	]
	#Every row is built hidden first, so the panel already has its final size
	var value_labels : Array[Label] = []
	for stat in stats:
		value_labels.append(add_row(stat[0]))
	visible = true
	await get_tree().process_frame #Let the panel take its final size first
	#Panel pops in
	%Panel.pivot_offset = %Panel.size / 2
	%Panel.scale = Vector2(0.8, 0.8)
	%Panel.modulate.a = 0
	var pop = create_tween().set_parallel()
	pop.tween_property(%Panel, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(%Panel, "modulate:a", 1.0, 0.2)
	await pop.finished
	await show_stats(stats, value_labels)
	show_buttons()


func show_stats(stats: Array, value_labels: Array[Label]) -> void:
	for i in stats.size():
		var stat = stats[i]
		var value_label = value_labels[i]
		var formatter : Callable = stat[2]
		var row = value_label.get_parent()
		if skipped:
			row.modulate.a = 1
			value_label.text = formatter.call(stat[1])
			continue
		create_tween().tween_property(row, "modulate:a", 1.0, 0.2)
		#Count from 0 up to the final value
		count_tween = create_tween()
		count_tween.tween_method(func(v): value_label.text = formatter.call(v), 0.0, float(stat[1]), count_duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		await count_tween.finished
		if not skipped:
			await get_tree().create_timer(row_gap, true).timeout


#Adds a hidden "Name ........ value" row to the list and returns the value label
func add_row(stat_name: String) -> Label:
	var row = HBoxContainer.new()
	var name_label = Label.new()
	name_label.text = stat_name
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var value_label = Label.new()
	value_label.text = "0"
	value_label.add_theme_color_override("font_color", Color(0.85, 1, 0.6))
	row.add_child(name_label)
	row.add_child(value_label)
	%Stats.add_child(row)
	row.modulate.a = 0
	return value_label


func show_buttons() -> void:
	buttons_shown = true
	for button in %Buttons.get_children():
		button.disabled = false
		button.focus_mode = Control.FOCUS_ALL
	create_tween().tween_property(%Buttons, "modulate:a", 1.0, 0.3)
	%RetryButton.grab_focus()


#Any key or click while counting jumps straight to the end
func _unhandled_input(event: InputEvent) -> void:
	if not visible or skipped or buttons_shown:
		return
	if event.is_pressed() and not event.is_echo() and (event is InputEventKey or event is InputEventMouseButton):
		skipped = true
		if count_tween and count_tween.is_running():
			count_tween.custom_step(count_duration) #Finish the current count instantly
		get_viewport().set_input_as_handled()


func format_time(seconds: float) -> String:
	var total = int(seconds)
	@warning_ignore("integer_division")
	return "%d:%02d" % [total / 60, total % 60]


func format_int(value: float) -> String:
	return str(int(round(value)))


func format_percent(value: float) -> String:
	return "%d%%" % roundi(value)


func _on_retry_button_pressed() -> void:
	Audio.play("click", 0)
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_menu_button_pressed() -> void:
	Audio.play("click", 0)
	get_tree().paused = false
	get_tree().change_scene_to_file(menu_scene)
