extends Node2D
#Expanding ring drawn by the Shockwave ability. Only visual, the damage is done by shockwave.gd


var radius : float = 80
var current_radius : float = 0
var color : Color = Color(0.6, 0.8, 1.0)


func _ready() -> void:
	z_index = 5
	var tween = create_tween().set_parallel()
	tween.tween_property(self, "current_radius", radius, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(self, "modulate:a", 0.0, 0.3).set_delay(0.05)
	tween.chain().tween_callback(queue_free)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_arc(Vector2.ZERO, current_radius, 0, TAU, 48, color, 4.0)
	draw_arc(Vector2.ZERO, current_radius * 0.7, 0, TAU, 48, Color(color, 0.4), 2.0)
