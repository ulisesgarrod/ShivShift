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
var knockback : float = 0 #Push given to enemies hit by the dash (0 = none, unlocked by an upgrade)

var is_charging = false
var charge_duration : float = 0.5
var charge_timer : float = 0.0
var charge_load : float = 0.0
var perfect_charge_min : float = 0.7
var perfect_charge_max : float = 0.9
var is_perfect_dash: bool = false

var hit_enemies : Array = [] #Enemies hit by the current dash

signal health_changed(health: float, max_health: float)
var max_health : float = 100
var health : float = 100

signal xp_changed(xp: float, xp_to_level: float, level: int)
signal leveled_up(level: int)
var level : int = 1
var xp : float = 0
var xp_to_level : float = 10 #XP needed for the next level
var upgrades : Array[Upgrade] = [] #Abilities picked so far

func _physics_process(_delta: float) -> void:
	if is_charging == true: #Charge state
		velocity = Vector2.ZERO
		direction = Input.get_vector("left", "right", "up", "down")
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
			is_perfect_dash = false 
			hit_enemies.clear()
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
	if is_perfect_dash:
		dash_damage = perfect_dash_bonus*base_dash_damage
	else:
		dash_damage = base_dash_damage
	$ChargeBar.visible = false

func deal_dash_damage() -> void:
	for body in $DashHitbox.get_overlapping_bodies():
		if body.has_method("take_damage") and body not in hit_enemies:
			hit_enemies.append(body)
			body.take_damage(dash_damage)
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

func gain_xp(amount: float) -> void:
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
