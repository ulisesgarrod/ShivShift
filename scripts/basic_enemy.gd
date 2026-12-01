extends CharacterBody2D


@export var player_reference : CharacterBody2D
@export var type : Enemy
@export var health : float = 1
@export var xp_orb : PackedScene = preload("res://scenes/xp_orb.tscn")
var direction : Vector2
var speed : float = 100
var contact_damage : float = 10 #Damage dealt to the player on touch
var knockback_scale : float = 1
var knockback_velocity : Vector2 #Push from hits, fades out over time
@export var knockback_decay : float = 10 #How fast the push fades, the enemy slides force/decay pixels

#Walk animation from the character sheet (12 columns x 4 rows, rows: up, left, down, right)
@export var walk_fps : float = 8
const WALK_CYCLE = [0, 1, 2, 1]
var sheet_column : int
var walk_time : float


func _ready() -> void:
	add_to_group("enemies") #So abilities can find every enemy
	#If an EnemyType is assigned, its stats and look come from it
	if type:
		health = type.health
		speed = type.speed
		contact_damage = type.damage
		sheet_column = type.sheet_column
		knockback_scale = type.knockback_scale
		$Sprite2D.self_modulate = type.tint #self_modulate, so the white hit flash on modulate still works
		$Sprite2D.scale *= type.size
		$CollisionShape2D.scale *= type.size
	else:
		sheet_column = 6
	walk_time = randf() * WALK_CYCLE.size()


func _physics_process(_delta: float) -> void:
	var chase = (player_reference.global_position - global_position).normalized() * speed
	if knockback_velocity.length() > 10:
		#Being pushed: it slides back and stops chasing until the push fades
		velocity = knockback_velocity
		knockback_velocity *= exp(-knockback_decay * _delta)
	else:
		knockback_velocity = Vector2.ZERO
		velocity = chase
	move_and_slide()
	#Keep facing the player while being pushed back
	animate(_delta, chase)


func animate(delta: float, facing: Vector2) -> void:
	var row : int
	if abs(facing.x) > abs(facing.y):
		row = 3 if facing.x > 0 else 1
	else:
		row = 2 if facing.y > 0 else 0
	walk_time += delta * walk_fps
	var step = WALK_CYCLE[int(walk_time) % WALK_CYCLE.size()]
	$Sprite2D.frame = row * $Sprite2D.hframes + sheet_column + step


func take_damage(amount : float, big_hit : bool = false) -> void:
	if is_queued_for_deletion():
		return
	DamageNumber.spawn(global_position, amount, big_hit)
	health -= amount
	if health <= 0:
		die()
		return
	#White flash to show the hit
	$Sprite2D.modulate = Color(3, 3, 3)
	create_tween().tween_property($Sprite2D, "modulate", Color.WHITE, 0.15)


#Pushes the enemy, force is a velocity in pixels/s
func apply_knockback(force: Vector2) -> void:
	knockback_velocity += force * knockback_scale


func die() -> void:
	if is_queued_for_deletion():
		return #Already dead (hit twice in the same frame)
	if player_reference:
		player_reference.register_kill()
	Audio.play("enemy_death")
	DeathBurst.spawn(global_position + Vector2(0, -8), Color(0.45, 0.6, 1.0)) #Police blue
	#Drop an XP orb where the enemy died
	var orb = xp_orb.instantiate()
	if type:
		orb.xp_value = type.xp_value
	orb.global_position = global_position
	get_tree().current_scene.add_child.call_deferred(orb)
	queue_free()
