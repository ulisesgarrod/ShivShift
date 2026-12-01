extends Node
#Global sound player (autoload "Audio"). From any script:
#	Audio.play("hit")                    -> plays assets/audio/sfx/hit.wav
#	Audio.play_music(Audio.MUSIC_GAME)   -> fades to that track and loops it
#M mutes/unmutes everything


const SFX_FOLDER = "res://assets/audio/sfx/"
const MUSIC_GAME = preload("res://assets/audio/music/game.ogg")
const MUSIC_MENU = preload("res://assets/audio/music/menu.ogg")

#Volume (dB) of each sound, so the loud ones can be lowered without regenerating them
const SFX_VOLUME = {
	"dash": -8.0, "perfect_dash": -6.0, "hit": -6.0, "enemy_death": -10.0, "player_hurt": -4.0,
	"xp": -14.0, "level_up": -6.0, "shiv": -10.0, "shockwave": -4.0, "game_over": -4.0, "click": -12.0,
}
const MAX_PER_SOUND = 4 #Same sound playing at once (stops 100 enemies dying from being deafening)
const MIN_INTERVAL = 0.03 #Seconds before the same sound can start again
@export var music_volume : float = -12.0
@export var pool_size : int = 24

var streams : Dictionary = {} #Sound name -> AudioStream
var players : Array[AudioStreamPlayer] = []
var last_played : Dictionary = {} #Sound name -> time it last started
var music : AudioStreamPlayer
var muted : bool = false
var volume : float = 1.0 #Master volume 0-1, set from the pause menu and saved between sessions
const SETTINGS_FILE = "user://settings.cfg"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS #Sounds keep playing on pause screens
	for sound in SFX_VOLUME:
		streams[sound] = load(SFX_FOLDER + sound + ".wav")
	for i in pool_size:
		var player = AudioStreamPlayer.new()
		add_child(player)
		players.append(player)
	music = AudioStreamPlayer.new()
	add_child(music)
	var settings = ConfigFile.new()
	settings.load(SETTINGS_FILE) #Missing on the first run, then the default stays
	set_volume(settings.get_value("audio", "volume", 1.0), false)


func play(sound: String, pitch_variation: float = 0.08) -> void:
	if not streams.has(sound):
		push_warning("Unknown sound: " + sound)
		return
	var now = Time.get_ticks_msec() / 1000.0
	if now - last_played.get(sound, -1.0) < MIN_INTERVAL:
		return
	var playing_count = 0
	var free_player : AudioStreamPlayer = null
	for player in players:
		if player.playing:
			if player.stream == streams[sound]:
				playing_count += 1
		elif free_player == null:
			free_player = player
	if playing_count >= MAX_PER_SOUND or free_player == null:
		return
	last_played[sound] = now
	free_player.stream = streams[sound]
	free_player.volume_db = SFX_VOLUME[sound]
	free_player.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation) #Small changes so repeats don't sound robotic
	free_player.play()


func play_music(track: AudioStream, fade_time: float = 0.6) -> void:
	if music.stream == track and music.playing:
		return
	if track is AudioStreamOggVorbis:
		track.loop = true
	var tween = create_tween()
	if music.playing:
		tween.tween_property(music, "volume_db", -40.0, fade_time / 2)
	tween.tween_callback(func():
		music.stream = track
		music.volume_db = -40.0
		music.play())
	tween.tween_property(music, "volume_db", music_volume, fade_time)


func stop_music(fade_time: float = 0.6) -> void:
	var tween = create_tween()
	tween.tween_property(music, "volume_db", -40.0, fade_time)
	tween.tween_callback(music.stop)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		muted = not muted
		set_volume(volume, false)


func set_volume(value: float, save: bool = true) -> void:
	volume = value
	AudioServer.set_bus_volume_db(0, linear_to_db(value))
	AudioServer.set_bus_mute(0, muted or value <= 0)
	if save:
		var settings = ConfigFile.new()
		settings.set_value("audio", "volume", value)
		settings.save(SETTINGS_FILE)
