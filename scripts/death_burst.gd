extends CPUParticles2D
#Little burst of pixels when an enemy dies. Use: DeathBurst.spawn(global_position, color)
class_name DeathBurst


static func spawn(where: Vector2, color: Color) -> void:
	var tree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return
	var burst = DeathBurst.new()
	burst.global_position = where
	burst.z_index = 5
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.amount = 14
	burst.lifetime = 0.45
	burst.direction = Vector2.UP
	burst.spread = 180
	burst.gravity = Vector2(0, 400)
	burst.initial_velocity_min = 80
	burst.initial_velocity_max = 170
	burst.scale_amount_min = 2
	burst.scale_amount_max = 4
	burst.color = color
	burst.color_ramp = Gradient.new()
	burst.color_ramp.set_color(0, Color.WHITE)
	burst.color_ramp.set_color(1, Color(1, 1, 1, 0))
	tree.current_scene.add_child(burst)
	burst.emitting = true
	burst.finished.connect(burst.queue_free)
