extends Node2D
class_name DamageNumber
#Number that pops up where something got hit, floats up and fades out.
#Use: DamageNumber.spawn(global_position, 2.5, true)


const BIG_COLOR = Color(1, 0.85, 0.3) #Perfect dash hits
const NORMAL_COLOR = Color(1, 1, 1)


static func spawn(where: Vector2, amount: float, big: bool = false) -> void:
	var tree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return
	var number = DamageNumber.new()
	number.global_position = where + Vector2(randf_range(-6, 6), -20)
	number.z_index = 10
	var label = Label.new()
	label.text = ("%.1f" % amount).rstrip("0").rstrip(".")
	label.add_theme_font_size_override("font_size", 20 if big else 14)
	label.add_theme_color_override("font_color", BIG_COLOR if big else NORMAL_COLOR)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(-20, -10)
	label.size = Vector2(40, 20)
	number.add_child(label)
	tree.current_scene.add_child(number)
	#Pop, float up and fade
	number.scale = Vector2(0.5, 0.5)
	var tween = number.create_tween().set_parallel()
	tween.tween_property(number, "scale", Vector2(1.3, 1.3) if big else Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(number, "position:y", number.position.y - 24, 0.6).set_ease(Tween.EASE_OUT)
	tween.tween_property(number, "modulate:a", 0.0, 0.25).set_delay(0.35)
	tween.chain().tween_callback(number.queue_free)
