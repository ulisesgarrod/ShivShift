extends Camera2D
#Camera that can shake. Call shake(strength) from anywhere: get_viewport().get_camera_2d().shake(6)


var strength : float = 0 #Max pixels the camera moves right now
@export var decay : float = 30 #How fast the shake calms down (pixels per second)


func shake(amount: float) -> void:
	strength = maxf(strength, amount) #A big shake isn't cut short by a small one


func _process(delta: float) -> void:
	if strength <= 0:
		offset = Vector2.ZERO
		return
	offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength
	strength = maxf(strength - decay * delta, 0)
