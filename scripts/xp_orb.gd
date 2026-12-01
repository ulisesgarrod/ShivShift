extends Area2D
#XP dropped by enemies. Floats in place and flies to the player when they get close


@export var xp_value : float = 1
@export var pickup_distance : float = 10 #How close it has to get to be collected
@export var fly_acceleration : float = 1200

var target : Node2D #Player the orb is flying to
var fly_speed : float = 0


func _ready() -> void:
	#Pop in when dropped
	$Visual.scale = Vector2.ZERO
	create_tween().tween_property($Visual, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	#Float up and down forever
	var bob = create_tween().set_loops()
	bob.tween_property($Visual, "position:y", -3.0, 0.6).set_trans(Tween.TRANS_SINE)
	bob.tween_property($Visual, "position:y", 0.0, 0.6).set_trans(Tween.TRANS_SINE)
	#Glow pulse
	var pulse = create_tween().set_loops()
	pulse.tween_property($Visual/Glow, "modulate:a", 0.25, 0.5)
	pulse.tween_property($Visual/Glow, "modulate:a", 0.6, 0.5)


func _process(delta: float) -> void:
	$Visual/Twinkle.rotation += delta * 2


func _physics_process(delta: float) -> void:
	if target == null:
		return
	fly_speed += fly_acceleration * delta
	global_position = global_position.move_toward(target.global_position, fly_speed * delta)
	if global_position.distance_to(target.global_position) <= pickup_distance:
		target.gain_xp(xp_value)
		Audio.play("xp", 0.15)
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if target == null and body.has_method("gain_xp"):
		target = body
