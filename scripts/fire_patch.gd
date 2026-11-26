extends Area2D
#A patch of fire left by the Fire Trail ability. Burns enemies standing on it


@export var damage : float = 1
@export var lifetime : float = 2.0
@export var tick_interval : float = 0.5 #Seconds between each burn
@export var animation_fps : float = 12
@export var flame_sheets : Array[Texture2D] = [ #Sprite sheets of 8 frames each
	preload("res://assets/pixel_fire/fire_1.png"),
	preload("res://assets/pixel_fire/fire_2.png"),
	preload("res://assets/pixel_fire/fire_3.png"),
	preload("res://assets/pixel_fire/fire_4.png"),
]

var tick_timer : float = 0.1 #First burn happens almost instantly
var burning : bool = true
var animation_time : float
var fps : float

@onready var flame : Sprite2D = $Visual/Flame


func _ready() -> void:
	#Random variations so a trail doesn't look like copies of the same flame
	flame.texture = flame_sheets.pick_random()
	flame.flip_h = randf() < 0.5
	animation_time = randf() * flame.hframes
	fps = animation_fps * randf_range(0.85, 1.15)

	#Grow up from the ground
	var full_scale = $Visual.scale
	$Visual.scale = Vector2(full_scale.x, 0)
	create_tween().tween_property($Visual, "scale", full_scale, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	#Burn, then die down by shrinking into the ground and fading
	var tween = create_tween()
	tween.tween_interval(lifetime * 0.8)
	tween.tween_callback(extinguish)
	tween.set_parallel()
	tween.tween_property($Visual, "scale", Vector2(full_scale.x * 0.6, 0), lifetime * 0.2).set_ease(Tween.EASE_IN)
	tween.tween_property($Visual, "modulate:a", 0.0, lifetime * 0.2)
	tween.chain().tween_callback(queue_free)


func _process(delta: float) -> void:
	animation_time += delta * fps
	flame.frame = int(animation_time) % flame.hframes


func _physics_process(delta: float) -> void:
	if not burning:
		return
	tick_timer -= delta
	if tick_timer <= 0:
		tick_timer = tick_interval
		for body in get_overlapping_bodies():
			if body.has_method("take_damage"):
				body.take_damage(damage)


func extinguish() -> void:
	burning = false
	$Visual/Embers.emitting = false
