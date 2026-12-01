extends Sprite2D
#Animates the prisoner sprite by reading the player's state (idle, run, charging, dashing).
#Every sheet has 64x64 frames and 4 rows: down, left, right, up


const ANIMATIONS = {
	"idle": {"texture": preload("res://assets/characters/prisoner/idle.png"), "frames": 12, "fps": 8.0},
	"run": {"texture": preload("res://assets/characters/prisoner/run.png"), "frames": 8, "fps": 12.0},
	"dash": {"texture": preload("res://assets/characters/prisoner/dash.png"), "frames": 8, "fps": 0.0},
	"death": {"texture": preload("res://assets/characters/prisoner/death.png"), "frames": 7, "fps": 10.0},
}
const WINDUP_FRAMES = 3 #First dash frames are the wind up, shown while charging
enum Facing { DOWN, LEFT, RIGHT, UP }

var current : String = ""
var facing : int = Facing.DOWN
var anim_time : float = 0
var dash_total : float = 0 #Length of the current dash, to spread the swing over it

@onready var player : CharacterBody2D = get_parent()


func _process(delta: float) -> void:
	if player.is_dead:
		#Plays once and stays on the last frame
		play("death")
		anim_time += delta * ANIMATIONS.death.fps
		show_frame(mini(int(anim_time), ANIMATIONS.death.frames - 1))
		return
	if player.is_dashing:
		if current != "dash" or dash_total == 0:
			dash_total = maxf(player.dash_timer, 0.01)
		play("dash")
		face(player.velocity)
		#Swing frames (after the wind up) follow how far into the dash we are
		var progress = 1.0 - clampf(player.dash_timer / dash_total, 0, 1)
		var swing_frames = ANIMATIONS.dash.frames - WINDUP_FRAMES
		show_frame(WINDUP_FRAMES + mini(int(progress * swing_frames), swing_frames - 1))
		return
	dash_total = 0
	if player.is_charging:
		play("dash")
		face(player.direction)
		#Wind up grows with the charge
		show_frame(mini(int(player.charge_load * WINDUP_FRAMES), WINDUP_FRAMES - 1))
		return
	if player.velocity.length() > 1:
		play("run")
		face(player.velocity)
	else:
		play("idle")
	anim_time += delta * ANIMATIONS[current].fps
	show_frame(int(anim_time) % ANIMATIONS[current].frames)


func play(animation: String) -> void:
	if animation == current:
		return
	current = animation
	anim_time = 0
	texture = ANIMATIONS[animation].texture
	hframes = ANIMATIONS[animation].frames
	vframes = 4


func face(direction: Vector2) -> void:
	if direction.length() < 0.01:
		return
	if abs(direction.x) > abs(direction.y):
		facing = Facing.RIGHT if direction.x > 0 else Facing.LEFT
	else:
		facing = Facing.DOWN if direction.y > 0 else Facing.UP


func show_frame(index: int) -> void:
	frame = facing * hframes + index
