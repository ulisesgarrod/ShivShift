extends Control
#Start menu: Play starts the game, Credits shows who made the assets we use


@export_file("*.tscn") var game_scene : String = "res://scenes/escena.tscn"

#Add a new entry here every time we download an asset (check its license first)
const CREDITS = """[center][color=#d9ff99]GAME[/color]
Emilio & Ulises
Made with [url=https://godotengine.org]Godot Engine[/url] for GitHub Game Off 2026

[color=#d9ff99]PRISONER[/color]
[url=https://free-game-assets.itch.io/free-base-4-direction-male-character-pixel-art]Free Base 4-Direction Male Character[/url] by CraftPix.net

[color=#d9ff99]OFFICERS[/color]
[url=https://spriter-theo.itch.io/modern-fantasy-jrpg-character-sprites]Modern Fantasy JRPG Character Sprites[/url] by spriter-theo
Licensed under [url=https://creativecommons.org/licenses/by/4.0/]CC BY 4.0[/url]

[color=#d9ff99]MAP[/color]
[url=https://zedpixel.itch.io/pixel-woods-top-down-asset-pack]Pixel 16 Woods[/url] by zedpixel

[color=#d9ff99]FIRE[/color]
[url=https://devkidd.itch.io/pixel-fire-asset-pack]Pixel Fire Asset Pack[/url] by devkidd

[color=#d9ff99]PARTICLES[/color]
[url=https://kenney.nl]Particle Pack[/url] by Kenney (CC0)

[color=#d9ff99]UI[/color]
[url=https://kingocat.itch.io/bars-and-buttons]Bars and Buttons[/url] by kingocat

[color=#d9ff99]SOUND & MUSIC[/color]
Original chiptune made for ShivShift[/center]"""


func _ready() -> void:
	Engine.time_scale = 1.0
	Audio.play_music(Audio.MUSIC_MENU)
	%CreditsText.text = CREDITS
	%Credits.visible = false
	%PlayButton.grab_focus()


func _on_play_button_pressed() -> void:
	Audio.play("click", 0)
	get_tree().change_scene_to_file(game_scene)


func _on_credits_button_pressed() -> void:
	Audio.play("click", 0)
	%MainButtons.visible = false
	%Credits.visible = true
	%BackButton.grab_focus()


func _on_back_button_pressed() -> void:
	Audio.play("click", 0)
	%Credits.visible = false
	%MainButtons.visible = true
	%CreditsButton.grab_focus()


#Links in the credits open in the browser
func _on_credits_text_meta_clicked(meta: Variant) -> void:
	OS.shell_open(str(meta))


#Esc also closes the credits
func _unhandled_input(event: InputEvent) -> void:
	if %Credits.visible and event.is_action_pressed("ui_cancel"):
		_on_back_button_pressed()
		get_viewport().set_input_as_handled()
