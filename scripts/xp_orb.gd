extends Area2D


@export var xp_value : float = 1


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("gain_xp"):
		body.gain_xp(xp_value)
		queue_free()
