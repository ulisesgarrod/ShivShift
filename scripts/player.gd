extends CharacterBody2D


var speed : float = 170
var direction = Vector2.ZERO

var is_dashing = false
var dash_speed : float = 500
var dash_duration : float = 0.2
var dash_timer : float = 0.0
var base_dash_damage : float = 1
var dash_damage : float = 1
var perfect_dash_bonus: float = 2
var knockback : float = 400 #Push given to enemies hit by the dash, Shoulder Charge raises it
var dash_recovery : float = 0.25 #Invulnerability after a dash ends, so a surviving enemy can't hit you right away

var is_charging = false
var charge_duration : float = 0.5
var charge_timer : float = 0.0
var charge_load : float = 0.0
var perfect_charge_min : float = 0.7
var perfect_charge_max : float = 0.9
var is_perfect_dash: bool = false

var hit_enemies : Array = [] #Enemies hit by the current dash

var charge_move_factor : float = 0 #Share of normal speed you keep while charging (0 = can't move, unlocked by an upgrade)
var dash_invulnerable : bool = false #Untouchable upgrade: no damage while dashing
var heal_per_kill : float = 0 #Bloodthirst upgrade: health recovered for each enemy killed

#Abilities like Shiv Throw and Shockwave listen to these
signal perfect_dash_started(direction: Vector2)
signal perfect_dash_finished

signal health_changed(health: float, max_health: float)
signal died
var max_health : float = 100
var health : float = 100
var regeneration : float = 0 #Health recovered per second (upgrade)
var hurt_cooldown : float = 0.6 #Seconds of invulnerability after being hit
var hurt_timer : float = 0
var is_dead : bool = false

signal xp_changed(xp: float, xp_to_level: float, level: int)
signal leveled_up(level: int)
var level : int = 1
var xp : float = 0
var xp_to_level : float = 10 #XP needed for the next level
var upgrades : Array[Upgrade] = [] #Abilities picked so far

#Run stats, shown on the game over screen
var time_alive : float = 0
var total_xp : float = 0
var enemies_killed : int = 0
var perfect_dashes : int = 0
var total_dashes : int = 0

func _physics_process(_delta: float) -> void:
	if is_dead:
		return
	time_alive += _delta
	regenerate(_delta)
	take_contact_damage(_delta)
	if is_charging == true: #Charge state
		direction = Input.get_vector("left", "right", "up", "down")
		velocity = direction * speed * charge_move_factor
		move_and_slide()
		charge_timer += _delta
		
		update_charge_bar()
		
		if Input.is_action_just_released("attack"):
			execute_dash(charge_timer)
		elif (charge_timer) >= charge_duration:
			execute_dash(charge_duration)
	elif is_dashing == true: #Dash movement
		dash_timer -= _delta
		velocity = direction * dash_speed
		move_and_slide()
		deal_dash_damage()
		if (dash_timer) <= 0:
			is_dashing = false
			hurt_timer = maxf(hurt_timer, dash_recovery)
			if is_perfect_dash:
				perfect_dash_finished.emit()
			is_perfect_dash = false 
			hit_enemies.clear()
			$Sprite2D.self_modulate.a = 1.0
	else: #Normal state
		velocity = Input.get_vector("left", "right", "up", "down") * speed
		move_and_slide()
		if Input.is_action_just_pressed("attack"):
			charge()

func charge() -> void:
	if is_dashing == true || is_charging == true:
		return
	is_charging = true
	charge_timer = 0.0
	$ChargeBar.visible = true
	$ChargeBar.value = 0.0

func execute_dash(timer: float) -> void:
	is_charging = false
	is_dashing = true
	charge_load = clampf(timer / charge_duration, 0.0, 1.0) #Turning the charged time into a value between 0 and 1
	dash_timer = dash_duration * maxf(charge_load, 0.3) #Max between charge_load and the minimun duration
	is_perfect_dash = charge_load >= perfect_charge_min && charge_load <= perfect_charge_max 
	total_dashes += 1
	if is_perfect_dash:
		perfect_dashes += 1
		dash_damage = perfect_dash_bonus*base_dash_damage
	else:
		dash_damage = base_dash_damage
	$ChargeBar.visible = false
	Audio.play("dash")
	if is_perfect_dash:
		Audio.play("perfect_dash", 0)
		shake_camera(3)
		perfect_dash_started.emit(direction)
	if dash_invulnerable:
		$Sprite2D.self_modulate.a = 0.5 #See-through while untouchable

func deal_dash_damage() -> void:
	for body in $DashHitbox.get_overlapping_bodies():
		if body.has_method("take_damage") and body not in hit_enemies:
			if hit_enemies.is_empty() and is_perfect_dash:
				hit_stop(0.06) #Tiny freeze on the first perfect hit, makes it feel heavy
			hit_enemies.append(body)
			Audio.play("hit")
			body.take_damage(dash_damage, is_perfect_dash)
			if knockback > 0 and body.has_method("apply_knockback"):
				var away = (body.global_position - global_position).normalized()
				#Perfect dashes push twice as hard
				body.apply_knockback(away * knockback * (2.0 if is_perfect_dash else 1.0))

func update_charge_bar() -> void:
	charge_load = clampf(charge_timer / charge_duration, 0.0, 1.0)
	$ChargeBar.value = charge_load
	#Only the fill turns green, so the sword frame stays readable
	if charge_load >= perfect_charge_min and charge_load <= perfect_charge_max:
		$ChargeBar.tint_progress = Color(0.5, 1.6, 0.5)
	else:
		$ChargeBar.tint_progress = Color.WHITE

func is_invulnerable() -> bool:
	return hurt_timer > 0 or (dash_invulnerable and is_dashing)

#Enemies touching the player hurt it, the strongest one counts
func take_contact_damage(delta: float) -> void:
	hurt_timer -= delta
	if is_invulnerable():
		return
	var strongest : float = 0
	for body in $Hurtbox.get_overlapping_bodies():
		if is_dashing and body in hit_enemies:
			continue #The dash goes through the enemy it hits, that one can't hurt you mid-dash
		if "contact_damage" in body:
			strongest = maxf(strongest, body.contact_damage)
	if strongest > 0:
		take_damage(strongest)

func take_damage(amount: float) -> void:
	if is_dead or is_invulnerable():
		return
	health = maxf(health - amount, 0)
	hurt_timer = hurt_cooldown
	health_changed.emit(health, max_health)
	Audio.play("player_hurt", 0.05)
	shake_camera(7)
	#Red flash to show the hit
	$Sprite2D.modulate = Color(2.5, 0.5, 0.5)
	create_tween().tween_property($Sprite2D, "modulate", Color.WHITE, 0.25)
	if health <= 0:
		die()

func shake_camera(amount: float) -> void:
	var camera = get_viewport().get_camera_2d()
	if camera and camera.has_method("shake"):
		camera.shake(amount)

#Slows the whole game for a moment (real seconds)
func hit_stop(duration: float) -> void:
	Engine.time_scale = 0.05
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0

#Called by enemies when they die
func register_kill() -> void:
	enemies_killed += 1
	if heal_per_kill > 0:
		heal(heal_per_kill)

func heal(amount: float) -> void:
	if is_dead:
		return
	health = minf(health + amount, max_health)
	health_changed.emit(health, max_health)

func regenerate(delta: float) -> void:
	if regeneration > 0 and health < max_health:
		heal(regeneration * delta)

func die() -> void:
	is_dead = true
	is_charging = false
	is_dashing = false
	velocity = Vector2.ZERO
	$ChargeBar.visible = false
	died.emit() #The game over screen takes it from here

func gain_xp(amount: float) -> void:
	if is_dead:
		return
	total_xp += amount
	xp += amount
	while xp >= xp_to_level:
		xp -= xp_to_level
		level_up()
	xp_changed.emit(xp, xp_to_level, level)

func level_up() -> void:
	level += 1
	xp_to_level = round(xp_to_level * 1.5) #Each level needs more XP
	leveled_up.emit(level)

func add_upgrade(upgrade: Upgrade) -> void:
	upgrades.append(upgrade)
	upgrade.apply(self)
