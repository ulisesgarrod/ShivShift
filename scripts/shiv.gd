extends Area2D
#A thrown shiv. Flies straight, hurts the enemies it goes through and disappears


@export var speed : float = 520
@export var lifetime : float = 1.2
var damage : float = 1
var pierce : int = 1 #How many enemies it can hit before breaking
var direction : Vector2 = Vector2.RIGHT

var hit_enemies : Array = []


func _ready() -> void:
	rotation = direction.angle()
	get_tree().create_timer(lifetime, false).timeout.connect(queue_free)


func _physics_process(delta: float) -> void:
	position += direction * speed * delta


func _on_body_entered(body: Node2D) -> void:
	if pierce <= 0 or body in hit_enemies or not body.has_method("take_damage"):
		return
	hit_enemies.append(body)
	body.take_damage(damage)
	pierce -= 1
	if pierce <= 0:
		queue_free()
