extends CanvasLayer
#Pauses the game on level up and lets the player pick 1 of 3 random upgrades


@export var player : CharacterBody2D
@export var upgrade_pool : Array[Upgrade] = [] #Every ability that can show up
@export var options_count : int = 3

var pending_level_ups : int = 0 #Level ups still waiting for a pick


func _ready() -> void:
	visible = false
	player.leveled_up.connect(_on_player_leveled_up)


func _on_player_leveled_up(_level: int) -> void:
	if get_available().is_empty():
		return
	pending_level_ups += 1
	if not visible:
		Audio.play("level_up", 0)
		show_options()


func show_options() -> void:
	for child in %Options.get_children():
		%Options.remove_child(child)
		child.queue_free()

	for upgrade in pick_random_upgrades(options_count):
		var button = Button.new()
		button.custom_minimum_size = Vector2(220, 160)
		button.text = "%s\n[%s]\n\n%s" % [upgrade.name, upgrade.get_level_text(player), upgrade.get_card_text(player)]
		button.icon = upgrade.icon
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP #Icon on top, text below
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(_on_upgrade_chosen.bind(upgrade))
		%Options.add_child(button)

	visible = true
	get_tree().paused = true
	focus_first_option.call_deferred()


func focus_first_option() -> void:
	if %Options.get_child_count() > 0:
		%Options.get_child(0).grab_focus()


func get_available() -> Array[Upgrade]:
	var available : Array[Upgrade] = []
	available.assign(upgrade_pool.filter(func(u): return u.is_available(player)))
	return available


#Picks up to `count` different upgrades, rarer ones (lower weight) show up less often
func pick_random_upgrades(count: int) -> Array[Upgrade]:
	var candidates = get_available()
	var picked : Array[Upgrade] = []
	while picked.size() < count and not candidates.is_empty():
		var total = 0.0
		for upgrade in candidates:
			total += upgrade.weight
		var roll = randf() * total
		var chosen = candidates.back() #Fallback in case of float rounding
		for upgrade in candidates:
			roll -= upgrade.weight
			if roll <= 0:
				chosen = upgrade
				break
		picked.append(chosen)
		candidates.erase(chosen)
	return picked


func _on_upgrade_chosen(upgrade: Upgrade) -> void:
	Audio.play("click", 0)
	player.add_upgrade(upgrade)
	pending_level_ups -= 1
	if pending_level_ups > 0 and not get_available().is_empty():
		show_options()
	else:
		pending_level_ups = 0
		visible = false
		get_tree().paused = false
