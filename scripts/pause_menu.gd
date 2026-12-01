extends CanvasLayer
#Esc pauses the run: resume, change the volume or go back to the menu


@export_file("*.tscn") var menu_scene : String = "res://scenes/main_menu.tscn"


func _ready() -> void:
	visible = false
	%Volume.value = Audio.volume #Saved between sessions


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if visible:
		resume()
	elif not get_tree().paused: #Level up and game over screens pause too, don't open on top of them
		visible = true
		get_tree().paused = true
		%ResumeButton.grab_focus()
	get_viewport().set_input_as_handled()


func resume() -> void:
	visible = false
	get_tree().paused = false


func _on_volume_value_changed(value: float) -> void:
	Audio.set_volume(value)


func _on_resume_button_pressed() -> void:
	Audio.play("click", 0)
	resume()


func _on_menu_button_pressed() -> void:
	Audio.play("click", 0)
	get_tree().paused = false
	get_tree().change_scene_to_file(menu_scene)
